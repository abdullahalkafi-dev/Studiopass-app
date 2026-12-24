import 'dart:async';
import 'dart:io';
import 'dart:math' show Random;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/conversation_model.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/models/station_call_model.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/main/controllers/main_controller.dart';

/// What happened to a send attempt.
enum SendOutcome {
  /// Saved on the server.
  sent,

  /// Not attempted: nothing to send, show offline, no credits, or another send in progress.
  blocked,

  /// Attempted and failed (the bubble is marked failed and can be retried).
  failed,
}

/// What happened to a reply sent from the status viewer.
enum StatusReplyOutcome {
  sent,

  /// Refused, nothing charged
  noCredits,
  offAir,

  /// The status expired or takes no replies
  unavailable,

  /// No answer arrived: it may or may not have been saved. Sending again with the same id is safe.
  unconfirmed,
  failed,
}

class ChatController extends GetxController with WidgetsBindingObserver {
  var conversations = <ConversationModel>[].obs;
  var messages = <MessageModel>[].obs;

  /// The listener's calls with the open station: shown as cards between the messages
  final stationCalls = <StationCallModel>[].obs;
  int _callsRequestId = 0;
  var selectedTab = 0.obs;
  late final PageController pageController;
  var activeStationId = ''.obs;
  var activeMsisdn = ''.obs;
  var activeStationName = ''.obs;
  var activeStationLogo = ''.obs;
  var activeStationActive = false.obs;
  var remainingMessages = 0.obs;

  /// The conversation list and the open thread load independently: one finishing must never
  /// switch the other one's skeleton off (they used to share a single flag).
  final conversationsState = LoadState.initial.obs;
  final threadState = LoadState.initial.obs;
  final conversationsError = Rxn<String>();
  final threadError = Rxn<String>();
  final isLoadingMoreConversations = false.obs;
  final isLoadingOlder = false.obs;

  /// Older messages exist on the server and can be loaded by scrolling up.
  final hasOlderMessages = false.obs;

  var isSending = false.obs;
  var isCooldown = false.obs;
  var isSearchOpen = false.obs;
  var searchQuery = ''.obs;
  var currentPage = 1;
  var hasMore = true.obs;

  final messageController = TextEditingController();
  final searchController = TextEditingController();

  /// What the listener typed but did not send, per station. The single text box belongs to whichever chat is
  /// open; switching chats parks its text here and brings back the other chat's draft (or an empty box).
  final _drafts = <String, String>{};

  /// Search / Unread / Favourites run on the server over ALL conversations (the app only holds 20 at a time)
  Timer? _filterDebounce;
  int _filterRequestId = 0;
  int _filterPage = 1;
  bool _filterHasMore = false;
  final isFilterLoading = false.obs;

  /// The last search / filter request failed (null = fine). The list shows it with a Retry instead of "No matching…".
  final filterError = RxnString();
  final _filterWorkers = <Worker>[];

  /// Station replies already counted as unread (a socket event can arrive twice)
  final _countedReplyIds = <String>{};

  /// The thread list is built with `reverse: true`: offset 0 is the newest message at the bottom.
  final scrollController = ScrollController();
  StreamSubscription? _socketSubscription;
  StreamSubscription? _resyncSub;
  Worker? _showWorker;
  Worker? _tabWorker;

  /// Temp ids of in-flight optimistic sends — ignore socket echoes for these
  final _pendingSendIds = <String>{};

  /// One id per message, kept while the bubble exists, so a retry repeats the SAME send and the
  /// server returns the message it already saved instead of saving (and charging) it twice.
  final _clientIds = <String, String>{};

  /// Last known live state for the open chat (null = first load this session)
  bool? _lastShowActive;

  /// The chat screen is on screen (room joined, show tracked). False after the user left it.
  bool _screenOpen = false;

  /// The app is in front (not locked, not in the background)
  bool _appResumed = true;

  /// Another page (station profile, call screen) is on top of the chat
  bool _chatCovered = false;

  /// Chats whose "mark as read" did not reach the server; retried when the chat is seen again or the network returns
  final _readPending = <String>{};

  /// The listener can actually see the open chat right now
  bool get _chatVisible => _screenOpen && _appResumed && !_chatCovered;

  /// Called by the chat screen around pages opened on top of it
  void setChatCovered(bool covered) {
    _chatCovered = covered;
    if (!covered) _markOpenChatReadIfVisible();
  }

  void _markOpenChatReadIfVisible() {
    if (_chatVisible && activeStationId.value.isNotEmpty) {
      unawaited(markThreadRead(activeStationId.value));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    if (_appResumed) _markOpenChatReadIfVisible();
  }

  /// Newest-first paging of the open thread: page 1 is the newest 50 messages.
  int _threadPage = 1;

  /// Bumped for every thread load / station switch; a response carrying an older number is ignored.
  int _threadRequestId = 0;
  int _listRequestId = 0;
  DateTime? _lastListFetchAt;
  Timer? _listRefreshDebounce;

  static const int _pageSize = 50;

  /// Scroll to the newest message. [force] false = only when the reader is already near the bottom.
  void scrollToBottom({bool animated = true, bool force = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      if (!force && scrollController.offset > 200) return;
      if (animated) {
        scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        scrollController.jumpTo(0);
      }
    });
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    pageController = PageController(initialPage: selectedTab.value);
    scrollController.addListener(_onScroll);
    _connectSocket();
    _setupShowListener();
    fetchCreditBalance();
    fetchConversations();
    _cleanupOrphanedAudioFiles();

    // Refresh conversations when chat tab becomes active (but not on every quick tab flip)
    final mainController = Get.find<MainController>();
    _tabWorker = ever(mainController.selectedIndex, (int index) {
      if (index == 1) {
        final last = _lastListFetchAt;
        if (last == null || DateTime.now().difference(last) > const Duration(seconds: 30)) {
          refreshConversations();
        }
      }
    });

    // Network or socket came back, or the app returned from the background: catch up
    _resyncSub = AppResync.stream.listen((_) => _resync());

    // A new search text or another tab (All / Unread / Favourites): look in the full list on the server
    _filterWorkers
      ..add(ever(searchQuery, (_) => _onFilterChanged()))
      ..add(ever(selectedTab, (_) => _onFilterChanged()));
  }

  /// Fetch what may have been missed. The list keeps its content while this runs.
  void _resync() {
    for (final id in _readPending.toList()) {
      if (id == activeStationId.value && !_chatVisible) continue;
      unawaited(markThreadRead(id));
    }
    fetchCreditBalance();
    refreshConversations();
    if (_screenOpen && activeStationId.value.isNotEmpty && activeMsisdn.value.isNotEmpty) {
      fetchMessages(activeStationId.value, activeMsisdn.value);
      fetchStationCalls();
    }
  }

  void _cleanupOrphanedAudioFiles() {
    Future.microtask(() async {
      try {
        final tempDir = await getTemporaryDirectory();
        if (tempDir.existsSync()) {
          final now = DateTime.now();
          final files = tempDir.listSync();
          for (final entity in files) {
            if (entity is File && entity.path.contains('studiopass_vn_') && entity.path.endsWith('.m4a')) {
              final stat = entity.statSync();
              if (now.difference(stat.modified).inHours >= 24) {
                entity.deleteSync();
              }
            }
          }
        }
      } catch (e) {
        debugPrint('[ChatController] Error cleaning up orphaned voice notes: $e');
      }
    });
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _socketSubscription?.cancel();
    _resyncSub?.cancel();
    _showWorker?.dispose();
    _tabWorker?.dispose();
    for (final w in _filterWorkers) {
      w.dispose();
    }
    _filterDebounce?.cancel();
    _listRefreshDebounce?.cancel();
    ShowService.to.stopTracking();
    // Leave station room but keep socket alive for real-time messages
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    scrollController.removeListener(_onScroll);
    pageController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    // Near the top of a reversed list = near the oldest loaded message
    if (position.pixels >= position.maxScrollExtent - 300) {
      loadOlderMessages();
    }
  }

  void _setupShowListener() {
    _showWorker = ever(ShowService.to.isActive, (bool active) {
      if (activeStationId.value.isEmpty) return;
      // Not looking at a chat: changes of the show state are not news (and leaving a chat resets it)
      if (!_screenOpen) return;
      if (ShowService.to.wasStoppedManually) return;

      final previous = _lastShowActive;
      _lastShowActive = active;

      // First load after opening this chat — banner is the status.
      // Only nag if offline (messaging blocked). Never nag when live.
      if (previous == null) {
        if (!active) {
          Get.snackbar(
            'Station Offline',
            'Messaging resumes when the next show starts.',
            duration: const Duration(seconds: 4),
            backgroundColor: Colors.orange.withValues(alpha: 0.9),
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
        return;
      }

      // Real transition while chat is open
      if (previous == active) return;

      if (active) {
        Get.snackbar(
          'Show Started',
          '${ShowService.to.showName ?? "Show"} is now live!',
          duration: const Duration(seconds: 3),
          backgroundColor: const Color(0xFF00B4F5).withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
        _refreshCurrentChat();
      } else {
        Get.snackbar(
          'Show Ended',
          'Messaging resumes when the next show starts.',
          duration: const Duration(seconds: 5),
          backgroundColor: Colors.orange.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    });
  }

  void _refreshCurrentChat() {
    fetchCreditBalance();
    if (activeMsisdn.value.isNotEmpty) {
      fetchMessages(activeStationId.value, activeMsisdn.value);
    }
  }

  void _connectSocket() {
    SocketService.connect();
    _socketSubscription = SocketService.onNewMessage.listen((data) {
      try {
        _handleSocketMessage(data);
      } catch (e) {
        // One malformed event must never break the live stream for the rest of the session
        debugPrint('[ChatController] Ignored bad socket message: $e');
      }
    });
  }

  void _handleSocketMessage(Map<String, dynamic> data) {
    final event = data['event'] as String?;

    // Live edit (from this device or staff on another)
    if (event == 'message-edited') {
      final messageData = data['message'];
      if (messageData is Map) {
        final updated = MessageModel.fromJson(Map<String, dynamic>.from(messageData));
        final idx = messages.indexWhere((m) => m.id == updated.id);
        if (idx != -1) {
          messages[idx] = messages[idx].copyWith(
            text: updated.text,
            isEdited: true,
          );
        }
      }
      return;
    }

    // Live delete-for-everyone (staff or other device)
    if (event == 'message-deleted-for-everyone') {
      final messageId = data['messageId']?.toString() ??
          data['message']?['id']?.toString() ??
          data['message']?['_id']?.toString();
      if (messageId != null && messageId.isNotEmpty) {
        final idx = messages.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          messages[idx] = messages[idx].copyWith(
            deletedForEveryone: true,
            text: null,
            imageUrl: null,
            audioUrl: null,
            stickerUrl: null,
            mediaType: 'text',
          );
        }
      }
      return;
    }

    final messageData = data['message'];
    if (messageData == null) return;

    final newMessage = MessageModel.fromJson(messageData);

    // Own listener messages: HTTP response inserts the optimistic bubble.
    // Socket echo would double-render — skip them entirely.
    if (newMessage.isSentByMe) {
      return;
    }

    if (newMessage.conversationId == activeStationId.value) {
      final alreadyExists = messages.any((m) => m.id == newMessage.id);
      if (!alreadyExists) {
        messages.add(newMessage);
        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        // Follow new messages only when the reader is already at the bottom
        scrollToBottom(animated: true, force: false);
      }
    }
    _updateConversationLastMessage(newMessage);

    // A reply from the station: read at once when that chat is on screen, otherwise it is one more unread
    if (newMessage.senderId == 'station') {
      _onStationReply(newMessage);
    }
  }

  void _onStationReply(MessageModel reply) {
    final stationId = reply.conversationId;
    if (_chatVisible && activeStationId.value == stationId) {
      unawaited(markThreadRead(stationId));
      return;
    }
    if (!_countedReplyIds.add(reply.id)) return;
    if (_countedReplyIds.length > 300) _countedReplyIds.remove(_countedReplyIds.first);
    final i = conversations.indexWhere((c) => c.stationId == stationId);
    if (i != -1) {
      conversations[i] = conversations[i].copyWith(unreadCount: conversations[i].unreadCount + 1);
    }
  }

  /// The listener opened this chat: tell the server (its replies up to now are read) and clear the badge here.
  /// If the call fails the badge comes back at the next refresh, and opening the chat again retries.
  Future<void> markThreadRead(String stationId) async {
    if (stationId.isEmpty) return;
    final i = conversations.indexWhere((c) => c.stationId == stationId);
    if (i != -1 && conversations[i].unreadCount != 0) {
      conversations[i] = conversations[i].copyWith(unreadCount: 0);
    }
    try {
      final response = await ApiService.post(ApiEndpoints.messageThreadRead(stationId), {});
      if (response.statusCode < 200 || response.statusCode >= 300) {
        // The server did not take it: remember, and try again when the chat is seen again or the network returns
        _readPending.add(stationId);
        debugPrint('Mark as read refused: HTTP ${response.statusCode}');
        return;
      }
      _readPending.remove(stationId);
      // A list refresh that was answered just before this call finished may have brought the old count back
      if (_chatVisible && activeStationId.value == stationId) {
        final j = conversations.indexWhere((c) => c.stationId == stationId);
        if (j != -1 && conversations[j].unreadCount != 0) {
          conversations[j] = conversations[j].copyWith(unreadCount: 0);
        }
      }
    } catch (e) {
      _readPending.add(stationId);
      debugPrint('Could not mark the chat as read: $e');
    }
  }

  /// The listener followed / unfollowed a station: the chat list's Favourites follows at once
  void setFollowed(String stationId, bool following) {
    final i = conversations.indexWhere((c) => c.stationId == stationId);
    if (i == -1 || conversations[i].isFavourite == following) return;
    conversations[i] = conversations[i].copyWith(isFavourite: following);
  }

  List<ConversationModel> getConversationsForTab(int tabIndex) {
    List<ConversationModel> result;
    switch (tabIndex) {
      case 1:
        result = conversations.where((c) => c.unreadCount > 0).toList();
        break;
      case 2:
        result = conversations.where((c) => c.isFavourite).toList();
        break;
      default:
        result = conversations;
    }
    final query = searchQuery.value.toLowerCase().trim();
    if (query.isNotEmpty) {
      result = result.where((c) =>
        c.stationName.toLowerCase().contains(query) ||
        c.lastMessage.toLowerCase().contains(query)
      ).toList();
    }
    return result;
  }

  List<ConversationModel> get filteredConversations =>
      getConversationsForTab(selectedTab.value);

  void toggleSearch() {
    isSearchOpen.value = !isSearchOpen.value;
    if (!isSearchOpen.value) {
      searchQuery.value = '';
      searchController.clear();
    }
  }

  void changeTab(int index) {
    selectedTab.value = index;
    if (pageController.hasClients && pageController.page?.round() != index) {
      pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void onTabPageChanged(int index) {
    selectedTab.value = index;
  }

  bool _isNetworkProblem(Object e) =>
      e is TimeoutException || e is SocketException || e is http.ClientException;

  Future<void> fetchCreditBalance() async {
    try {
      final response = await ApiService.get(ApiEndpoints.creditBalance);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        remainingMessages.value = result['data']['balance'] ?? 0;
      }
    } catch (e) {
      debugPrint('Error fetching credit balance: $e');
      // No network: the offline banner already says so, and the last known balance stays on screen.
      // Only a real server problem is worth a message.
      if (!_isNetworkProblem(e)) {
        Get.snackbar(
          'Balance Error',
          'Could not load your Studio Credits balance. Please try again.',
        );
      }
    }
  }

  // ─── Conversation list ────────────────────────────────────────────────────

  Future<void> fetchConversations() async {
    final requestId = ++_listRequestId;
    final isFirstPage = currentPage == 1;
    if (isFirstPage) {
      conversationsState.value = conversations.isEmpty ? LoadState.loading : LoadState.refreshing;
    } else {
      isLoadingMoreConversations.value = true;
    }
    conversationsError.value = null;

    try {
      final response = await ApiService.get('${ApiEndpoints.messageThreads}?page=$currentPage&limit=20');
      final result = ApiService.handleResponse(response);
      // A newer request started meanwhile: its answer is the one that counts
      if (requestId != _listRequestId) return;

      if (result['success'] == true) {
        final data = result['data'];
        if (data is List) {
          final newConversations = data
              .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
              .toList();
          if (isFirstPage) {
            conversations.value = newConversations;
            // The refresh dropped older matches found by a search / filter: ask the server for them again
            if (isServerFilterActive) unawaited(_fetchFilterPage(reset: true));
          } else {
            _mergeConversations(newConversations);
          }
          hasMore.value = newConversations.length >= 20;
        }
      }
      _lastListFetchAt = DateTime.now();
      conversationsState.value = conversations.isEmpty ? LoadState.empty : LoadState.loaded;
    } catch (e) {
      debugPrint('Error fetching conversations: $e');
      if (requestId != _listRequestId) return;
      // A failed "load more" must not skip that page: allow trying it again
      if (!isFirstPage && currentPage > 1) currentPage--;
      conversationsError.value = ApiService.friendlyError(e);
      conversationsState.value = LoadState.error;
    } finally {
      if (requestId == _listRequestId) isLoadingMoreConversations.value = false;
    }
  }

  // ─── Search / Unread / Favourites over the full list ───────────────────────

  /// A search text is typed, or the Unread / Favourites tab is open
  bool get isServerFilterActive => searchQuery.value.trim().isNotEmpty || selectedTab.value != 0;

  String? get _serverFilterName => selectedTab.value == 1
      ? 'unread'
      : selectedTab.value == 2
          ? 'favourite'
          : null;

  void _onFilterChanged() {
    _filterDebounce?.cancel();
    if (!isServerFilterActive) {
      _filterRequestId++; // forget any answer still on its way
      filterError.value = null;
      isFilterLoading.value = false;
      isLoadingMoreConversations.value = false;
      return;
    }
    // Typing: wait for a pause. A tab change asks at once.
    final wait = searchQuery.value.trim().isEmpty ? Duration.zero : const Duration(milliseconds: 350);
    _filterDebounce = Timer(wait, () => _fetchFilterPage(reset: true));
  }

  /// Adds conversations we did not have yet (older ones found by a search), newest first.
  /// Ones already in the list keep their local state (unread count, favourite).
  void _mergeConversations(List<ConversationModel> found) {
    var changed = false;
    for (final c in found) {
      final i = conversations.indexWhere((x) => x.stationId == c.stationId);
      if (i == -1) {
        conversations.add(c);
        changed = true;
      } else {
        // The server's answer is newer than what we hold (followed since, new replies, new name): show it.
        // Only a last message we sent ourselves a moment ago may be newer than the server's copy.
        final local = conversations[i];
        final merged = local.lastMessageTime.isAfter(c.lastMessageTime)
            ? c.copyWith(lastMessage: local.lastMessage, lastMessageTime: local.lastMessageTime)
            : c;
        conversations[i] = merged;
        changed = true;
      }
    }
    if (changed) {
      conversations.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
    }
  }

  Future<void> _fetchFilterPage({required bool reset}) async {
    final query = searchQuery.value.trim();
    final filter = _serverFilterName;
    if (query.isEmpty && filter == null) return;
    if (reset) {
      _filterPage = 1;
      _filterHasMore = true;
    } else {
      if (!_filterHasMore || isFilterLoading.value) return;
      _filterPage++;
    }
    final requestId = ++_filterRequestId;
    filterError.value = null;
    isFilterLoading.value = true;
    if (!reset) isLoadingMoreConversations.value = true;
    try {
      var url = '${ApiEndpoints.messageThreads}?page=$_filterPage&limit=20';
      if (filter != null) url += '&filter=$filter';
      if (query.isNotEmpty) url += '&search=${Uri.encodeQueryComponent(query)}';
      final response = await ApiService.get(url);
      final result = ApiService.handleResponse(response);
      if (requestId != _filterRequestId) return; // another search started meanwhile
      final data = result['data'];
      if (result['success'] == true && data is List) {
        final found = data.map((e) => ConversationModel.fromJson(e as Map<String, dynamic>)).toList();
        _mergeConversations(found);
        _filterHasMore = found.length >= 20;
      }
    } catch (e) {
      debugPrint('Error searching conversations: $e');
      if (requestId == _filterRequestId) filterError.value = ApiService.friendlyError(e);
      // A failed "next page" is tried again on the next scroll
      if (!reset && requestId == _filterRequestId) _filterPage--;
    } finally {
      if (requestId == _filterRequestId) {
        isFilterLoading.value = false;
        isLoadingMoreConversations.value = false;
      }
    }
  }

  /// "Try again" after a failed search / filter
  Future<void> retryFilter() => _fetchFilterPage(reset: true);

  Future<void> loadMoreConversations() async {
    if (isServerFilterActive) {
      await _fetchFilterPage(reset: false);
      return;
    }
    if (isLoadingMoreConversations.value ||
        conversationsState.value == LoadState.loading ||
        conversationsState.value == LoadState.refreshing ||
        !hasMore.value) {
      return;
    }
    currentPage++;
    await fetchConversations();
  }

  Future<void> refreshConversations() async {
    currentPage = 1;
    hasMore.value = true;
    await fetchConversations();
  }

  /// A message arrived for a station we know nothing about yet: reload the list shortly (once, however many arrive).
  void _scheduleConversationsRefresh() {
    _listRefreshDebounce?.cancel();
    _listRefreshDebounce = Timer(const Duration(seconds: 1), refreshConversations);
  }

  Future<void> refreshMessages() async {
    if (activeStationId.value.isEmpty) return;
    // Parallel — was sequential (2× RTT)
    await Future.wait([
      fetchMessages(activeStationId.value, activeMsisdn.value),
      fetchCreditBalance(),
      fetchStationCalls(),
    ]);
  }

  /// The listener's latest calls with the open station (newest 50), for the chat timeline.
  /// A failure only leaves the cards out: messages never wait for this.
  Future<void> fetchStationCalls() async {
    final stationId = activeStationId.value;
    if (stationId.isEmpty) return;
    final requestId = ++_callsRequestId;
    try {
      final response = await ApiService.get('${ApiEndpoints.callHistory}?stationId=$stationId&limit=50')
          .timeout(const Duration(seconds: 15));
      final result = ApiService.handleResponse(response);
      if (requestId != _callsRequestId || activeStationId.value != stationId) return;
      final data = result['data'];
      if (result['success'] == true && data is List) {
        stationCalls.assignAll(
          data.whereType<Map>().map((c) => StationCallModel.fromJson(Map<String, dynamic>.from(c))),
        );
      }
    } catch (e) {
      debugPrint('Could not load calls for the chat timeline: $e');
    }
  }

  // ─── Open thread ──────────────────────────────────────────────────────────

  /// Park the open chat's unsent text and bring back the draft of [newStationId] (an empty box if none).
  /// No-op when the same station is opened again.
  void _swapDraft(String newStationId) {
    final old = activeStationId.value;
    if (old == newStationId) return;
    if (old.isNotEmpty) {
      final text = messageController.text;
      if (text.trim().isEmpty) {
        _drafts.remove(old);
      } else {
        _drafts[old] = text;
      }
    }
    final restored = _drafts[newStationId] ?? '';
    messageController.value = TextEditingValue(
      text: restored,
      selection: TextSelection.collapsed(offset: restored.length),
    );
  }

  /// Forget the previous thread and invalidate anything still loading for it.
  void _resetThread() {
    _threadRequestId++;
    _threadPage = 1;
    messages.clear();
    _callsRequestId++;
    stationCalls.clear();
    hasOlderMessages.value = false;
    isLoadingOlder.value = false;
    threadError.value = null;
    threadState.value = LoadState.loading;
  }

  List<MessageModel> _parseMessages(dynamic result, {required void Function(Map? meta) onMeta}) {
    final data = result['data'];
    List<dynamic> list;
    Map? meta;
    if (data is List) {
      list = data;
    } else if (data is Map<String, dynamic> && data['messages'] is List) {
      list = data['messages'];
      meta = data['meta'] is Map ? data['meta'] as Map : null;
    } else {
      list = [];
    }
    onMeta(meta);
    return list.map((e) => MessageModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Loads the NEWEST page of the thread (the server sorts newest-first when asked with `order=desc`).
  Future<void> fetchMessages(String stationId, String msisdn) async {
    final requestId = ++_threadRequestId;
    threadError.value = null;
    threadState.value = messages.isEmpty ? LoadState.loading : LoadState.refreshing;

    try {
      final response = await ApiService.get(
        '${ApiEndpoints.messageThread}?stationId=$stationId&msisdn=$msisdn&page=1&limit=$_pageSize&order=desc',
      );
      final result = ApiService.handleResponse(response);
      // The user opened another chat while this one was loading: drop this answer
      if (requestId != _threadRequestId || stationId != activeStationId.value) return;

      if (result['success'] == true) {
        Map? meta;
        final fetched = _parseMessages(result, onMeta: (m) => meta = m);

        // Bubbles that exist only on this phone (sending, failed) are not on the server: keep them
        final localOnly = messages
            .where((m) => m.id.startsWith('temp_') && (m.isFailed || m.isUploading))
            .toList();
        final merged = [...fetched, ...localOnly]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        messages.value = merged;

        _threadPage = 1;
        // An older server ignores `order` and answers oldest-first without saying so: then there is
        // nothing "older" to page through, exactly as before.
        final supportsNewestFirst = meta?['order'] == 'desc';
        final totalPages = (meta?['totalPage'] is num) ? (meta!['totalPage'] as num).toInt() : 1;
        hasOlderMessages.value = supportsNewestFirst && totalPages > 1;

        threadState.value = messages.isEmpty ? LoadState.empty : LoadState.loaded;
        scrollToBottom(animated: false);
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
      if (requestId != _threadRequestId) return;
      threadError.value = ApiService.friendlyError(e);
      threadState.value = LoadState.error;
    }
  }

  /// Called while scrolling up: appends the next page of older messages above the loaded ones.
  Future<void> loadOlderMessages() async {
    if (isLoadingOlder.value || !hasOlderMessages.value) return;
    final stationId = activeStationId.value;
    final msisdn = activeMsisdn.value;
    if (stationId.isEmpty || msisdn.isEmpty) return;

    final requestId = _threadRequestId;
    isLoadingOlder.value = true;
    try {
      final page = _threadPage + 1;
      final response = await ApiService.get(
        '${ApiEndpoints.messageThread}?stationId=$stationId&msisdn=$msisdn&page=$page&limit=$_pageSize&order=desc',
      );
      final result = ApiService.handleResponse(response);
      if (requestId != _threadRequestId || stationId != activeStationId.value) return;

      if (result['success'] == true) {
        Map? meta;
        final older = _parseMessages(result, onMeta: (m) => meta = m);
        final known = messages.map((m) => m.id).toSet();
        final fresh = older.where((m) => !known.contains(m.id)).toList();
        if (fresh.isNotEmpty) messages.insertAll(0, fresh);

        _threadPage = page;
        final totalPages = (meta?['totalPage'] is num) ? (meta!['totalPage'] as num).toInt() : page;
        hasOlderMessages.value = page < totalPages;
      }
    } catch (e) {
      // Stay quiet: scrolling to the top again tries once more
      debugPrint('Error loading older messages: $e');
    } finally {
      isLoadingOlder.value = false;
    }
  }

  void toggleFavourite(String stationId) {
    final convIndex = conversations.indexWhere((c) => c.stationId == stationId);
    if (convIndex != -1) {
      final conv = conversations[convIndex];
      final newFavourite = !conv.isFavourite;
      conversations[convIndex] = conv.copyWith(isFavourite: newFavourite);
      conversations.refresh();
      // Persist to SharedPreferences
      SharedPrefs.setFavouriteStation(stationId, newFavourite);
    }
  }

  void openConversation(String stationId, String msisdn, String stationName) {
    // Leave previous station room if any
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    ShowService.to.stopTracking();
    _swapDraft(stationId);
    activeStationId.value = stationId;
    activeMsisdn.value = msisdn;
    activeStationName.value = stationName;
    _resetThread();
    _screenOpen = true;
    _lastShowActive = null; // fresh open — no “Show Started” nag if already live
    // Ensure socket is connected before joining station room
    SocketService.connect();
    SocketService.joinStation(stationId);
    ShowService.to.startTracking(stationId);
    if (msisdn.isNotEmpty) {
      fetchMessages(stationId, msisdn);
    } else {
      threadState.value = LoadState.empty;
    }
    Get.toNamed('/chat/$stationId');
  }

  void openStationChat(String stationId, String stationName, String? stationLogo, bool isActive) {
    // Leave previous station room if any
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    ShowService.to.stopTracking();
    _swapDraft(stationId);
    activeStationId.value = stationId;
    activeStationName.value = stationName;
    activeStationLogo.value = stationLogo ?? '';
    activeStationActive.value = isActive;
    _resetThread();
    _screenOpen = true;
    _lastShowActive = null; // fresh open — banner only when live
    // Ensure socket is connected before joining station room
    SocketService.connect();
    SocketService.joinStation(stationId);
    ShowService.to.startTracking(stationId);

    final existing = conversations.firstWhereOrNull(
      (c) => c.stationId == stationId,
    );
    final msisdn = (existing?.msisdn?.isNotEmpty ?? false)
        ? existing!.msisdn!
        : (SharedPrefs.getUserData()?['phone'] as String? ?? '');
    activeMsisdn.value = msisdn;
    if (msisdn.isNotEmpty) {
      fetchMessages(stationId, msisdn);
    } else {
      threadState.value = LoadState.empty;
    }
    Get.toNamed('/chat/$stationId');
  }

  /// The chat screen appeared. Normal entries were prepared by [openStationChat] / [openConversation];
  /// a notification or deep link only gives the route, so the chat must load itself here.
  Future<void> onChatScreenOpened(String stationId) async {
    if (stationId.isEmpty) return;
    _screenOpen = true;
    _chatCovered = false;
    _markReadOnOpen(stationId);

    if (activeStationId.value == stationId) {
      // Prepared already. Coming back to a chat that was left: the room and the show tracking were released.
      SocketService.connect();
      SocketService.joinStation(stationId);
      if (!ShowService.to.isPolling.value) {
        _lastShowActive = null;
        ShowService.to.startTracking(stationId);
      }
      if (threadState.value == LoadState.initial && activeMsisdn.value.isNotEmpty) {
        fetchMessages(stationId, activeMsisdn.value);
      }
      // A chat prepared elsewhere (station card, chat list) has not loaded its call cards yet
      unawaited(fetchStationCalls());
      return;
    }

    await _openStationById(stationId);
  }

  void _markReadOnOpen(String stationId) {
    if (_appResumed) unawaited(markThreadRead(stationId));
  }

  /// The chat screen was left: stop listening to that station (battery, data), keep the data for the call bar.
  void onChatScreenClosed(String stationId) {
    if (!_screenOpen || activeStationId.value != stationId) return;
    _screenOpen = false;
    SocketService.leaveStation(stationId);
    ShowService.to.stopTracking();
  }

  /// The station for its profile page: from the home lists, or loaded by id when the lists do not have it yet
  /// (fresh install, a TV or channel chat opened from the Chats tab or a notification).
  Future<StationModel?> stationForProfile(String stationId) async {
    final known = _findKnownStation(stationId);
    if (known != null) return known;
    // Also fill the home lists: the profile page then switches to the live entry (follow state, counts)
    if (Get.isRegistered<HomeController>()) {
      unawaited(Get.find<HomeController>().fetchAllForFollowed());
    }
    try {
      final response = await ApiService.get('/station/$stationId').timeout(const Duration(seconds: 15));
      final data = ApiService.handleResponse(response)['data'];
      if (data is Map<String, dynamic>) return StationModel.fromJson(data);
    } catch (e) {
      debugPrint('Could not load station $stationId for its profile: $e');
    }
    return null;
  }

  StationModel? _findKnownStation(String stationId) {
    if (!Get.isRegistered<HomeController>()) return null;
    final home = Get.find<HomeController>();
    for (final list in [home.radioList, home.tvList, home.channelsList]) {
      final station = list.firstWhereOrNull((s) => s.id == stationId);
      if (station != null) return station;
    }
    return null;
  }

  Future<void> _openStationById(String stationId) async {
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    ShowService.to.stopTracking();

    final existing = conversations.firstWhereOrNull((c) => c.stationId == stationId);
    final known = _findKnownStation(stationId);

    _swapDraft(stationId);
    activeStationId.value = stationId;
    activeStationName.value = existing?.stationName ?? known?.name ?? '';
    activeStationLogo.value = existing?.stationLogo ?? known?.logo ?? '';
    activeStationActive.value = existing?.isActive ?? known?.isActive ?? false;
    final msisdn = (existing?.msisdn?.isNotEmpty ?? false)
        ? existing!.msisdn!
        : (SharedPrefs.getUserData()?['phone'] as String? ?? '');
    activeMsisdn.value = msisdn;

    _resetThread();
    _lastShowActive = null;
    SocketService.connect();
    SocketService.joinStation(stationId);
    ShowService.to.startTracking(stationId);

    unawaited(fetchStationCalls());
    if (msisdn.isNotEmpty) {
      unawaited(fetchMessages(stationId, msisdn));
    } else {
      threadState.value = LoadState.empty;
    }

    // Name and logo of a station we do not know yet (first contact through a notification)
    if (activeStationName.value.isEmpty) {
      try {
        final response = await ApiService.get('/station/$stationId');
        final data = ApiService.handleResponse(response)['data'];
        if (data is Map && activeStationId.value == stationId) {
          activeStationName.value = (data['name'] ?? '').toString();
          activeStationLogo.value = (data['logo'] ?? '').toString();
          activeStationActive.value = data['isActive'] == true;
        }
      } catch (e) {
        debugPrint('Could not load station $stationId for the chat header: $e');
      }
    }
  }

  // ─── Sending ──────────────────────────────────────────────────────────────

  Future<SendOutcome> sendMessage({
    String? imageUrl,
    String? audioUrl,
    String? stickerUrl,
    int? audioDuration,
    List<double>? waveform,
    String? pendingId,
    String? retryOfId,
    String? retryText,

    /// Text that belongs to this send (a photo caption). The typed draft is not used then.
    String? textOverride,

    /// The chat this send belongs to. Defaults to the open chat. A voice note or photo passes the chat it was made
    /// in: the listener may have opened another chat while it was uploading, and it must still reach the first one.
    String? stationId,
  }) async {
    // Only a plain text send takes (and empties) the typed draft. A sticker, photo or voice note never carries it
    // away: the draft stays in the box for the listener to send, or not.
    final usesDraft = retryText == null &&
        textOverride == null &&
        imageUrl == null &&
        audioUrl == null &&
        stickerUrl == null &&
        pendingId == null;
    final text = (retryText ?? textOverride ?? (usesDraft ? messageController.text : '')).trim();
    final hasPendingVoice = pendingId != null;
    final isRetry = retryOfId != null;
    final targetStationId = stationId ?? activeStationId.value;
    final inOpenChat = targetStationId == activeStationId.value;

    if (!hasPendingVoice &&
        !isRetry &&
        text.isEmpty &&
        imageUrl == null &&
        audioUrl == null &&
        stickerUrl == null) {
      return SendOutcome.blocked;
    }
    // A chat that was never prepared would post to station "": never send into the void
    if (targetStationId.isEmpty) {
      Get.snackbar('Chat not ready', 'Please close this chat and open it again.');
      return SendOutcome.blocked;
    }
    // The cooldown only stops double taps on the send button; a voice note that already uploaded must not wait for it
    if (!hasPendingVoice && (isSending.value || isCooldown.value)) return SendOutcome.blocked;

    // The live-show state we hold belongs to the open chat; for another chat the server decides
    if (inOpenChat && !_showAllowsMessaging) {
      Get.snackbar(
        'Show Offline',
        'Messaging is only available during live shows.',
      );
      return SendOutcome.blocked;
    }

    if (remainingMessages.value <= 0) {
      showQuotaModal();
      return SendOutcome.blocked;
    }

    if (!hasPendingVoice) {
      isSending.value = true;
      isCooldown.value = true;
    }

    // Instant optimistic message insertion (skip if a pending/failed bubble already exists)
    final tempId = pendingId ?? retryOfId ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final mediaType = stickerUrl != null
        ? 'sticker'
        : (audioUrl != null
            ? 'audio'
            : (imageUrl != null ? 'image' : 'text'));
    if (isRetry) {
      final idx = messages.indexWhere((m) => m.id == tempId);
      if (idx != -1) {
        messages[idx] = messages[idx].copyWith(isFailed: false, isUploading: false);
      }
      _pendingSendIds.add(tempId);
    } else if (!hasPendingVoice) {
      final optimisticMessage = MessageModel(
        id: tempId,
        conversationId: targetStationId,
        senderId: 'user',
        text: text.isNotEmpty ? text : null,
        imageUrl: imageUrl,
        audioUrl: audioUrl,
        stickerUrl: stickerUrl,
        audioDuration: audioDuration,
        mediaType: mediaType,
        timestamp: DateTime.now(),
        isSentByMe: true,
        isUploading: false,
      );

      if (inOpenChat) messages.add(optimisticMessage);
      _pendingSendIds.add(tempId);
      _updateConversationLastMessage(optimisticMessage);
      if (inOpenChat) scrollToBottom(animated: true);
    } else {
      _pendingSendIds.add(tempId);
    }

    // Optimistic balance decrement and text clear
    if (remainingMessages.value > 0) {
      remainingMessages.value = remainingMessages.value - 1;
    }
    if (usesDraft) {
      messageController.clear();
      _drafts.remove(targetStationId);
    }

    var outcome = SendOutcome.failed;
    try {
      final body = <String, dynamic>{
        'stationId': targetStationId,
      };
      if (text.isNotEmpty) body['content'] = text;
      if (imageUrl != null) body['imageUrl'] = imageUrl;
      if (audioUrl != null) body['audioUrl'] = audioUrl;
      if (stickerUrl != null) body['stickerUrl'] = stickerUrl;
      if (audioDuration != null) body['audioDuration'] = audioDuration;
      if (waveform != null && waveform.isNotEmpty) body['waveform'] = waveform;
      body['mediaType'] = mediaType;
      // One id per bubble (kept for retries): if the response is lost the request is repeated with the SAME id and
      // the server returns the message it already saved, instead of saving (and charging) it twice.
      body['clientMessageId'] = _clientIds.putIfAbsent(tempId, _newClientMessageId);

      final response = await _postWithOneRetry(ApiEndpoints.messageSend, body);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final messageData = result['data']['message'];
        final newBalance = result['data']['remainingBalance'];
        if (messageData != null) {
          var newMessage = MessageModel.fromJson(messageData);
          // Own voice note: keep playing it from the phone (instant, no download)
          final pendingIdx = messages.indexWhere((m) => m.id == tempId);
          final localAudio = pendingIdx != -1 ? messages[pendingIdx].localAudioPath : null;
          if (localAudio != null) {
            newMessage = newMessage.copyWith(
              localAudioPath: localAudio,
              waveform: newMessage.waveform ?? messages[pendingIdx].waveform,
            );
          }
          // Register real id so socket echo (if it arrives later) is ignored
          _pendingSendIds.add(newMessage.id);
          // Another chat may be open by now: its list must not get this message
          final stillOpen = activeStationId.value == targetStationId;
          final tempIdx = stillOpen ? messages.indexWhere((m) => m.id == tempId) : -1;
          if (tempIdx != -1) {
            messages[tempIdx] = newMessage;
          } else if (stillOpen) {
            final alreadyExists = messages.any((m) => m.id == newMessage.id);
            if (!alreadyExists) {
              messages.add(newMessage);
              messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
            }
          }
          _updateConversationLastMessage(newMessage);
          // Allow future sockets for this id only after the list is settled
          // Keep real id out of pending for a short window then clear temp
          _pendingSendIds.remove(tempId);
          _clientIds.remove(tempId);
          Future.delayed(const Duration(seconds: 2), () {
            _pendingSendIds.remove(newMessage.id);
          });
        }
        if (newBalance != null) {
          remainingMessages.value = newBalance;
        }
        outcome = SendOutcome.sent;
      } else {
        throw Exception(result['message'] ?? 'Failed to send message');
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      // Rollback optimistic balance and mark message failed (kept on screen: tap it to retry)
      remainingMessages.value = remainingMessages.value + 1;
      _pendingSendIds.remove(tempId);
      _failBubble(tempId);
      // The server may have charged before the answer got lost: show what it really says
      fetchCreditBalance();

      final errorMsg = e.toString();
      String userMessage;
      if (_isNetworkProblem(e)) {
        userMessage = 'No connection. Tap the message to try again.';
      } else if (errorMsg.contains('No active show')) {
        userMessage = 'No active show right now. Please try again during show hours.';
      } else if (errorMsg.contains('Insufficient credits')) {
        userMessage = AppFeatures.paymentsEnabled
            ? 'You don\'t have enough Studio Credits. Top up to keep messaging.'
            : 'You don\'t have enough Studio Credits. Contact StudioPass support to get more.';
      } else {
        userMessage = 'Failed to send message. Tap the message to try again.';
      }
      if (activeStationId.value != targetStationId) {
        // The bubble is in a chat that is not on screen: say which one
        final name = conversations.firstWhereOrNull((c) => c.stationId == targetStationId)?.stationName ?? 'that station';
        Get.snackbar('Not sent', 'Your message to $name was not sent. Open that chat and send it again.');
      } else {
        Get.snackbar('Error', userMessage);
      }
    } finally {
      if (!hasPendingVoice) {
        isSending.value = false;
        // 1-second cooldown delay to prevent double-clicks
        Future.delayed(const Duration(seconds: 1), () {
          isCooldown.value = false;
        });
      }
    }
    return outcome;
  }

  /// A reply typed on a station's status: a normal paid message in that station's chat, tagged with the status.
  /// The caller keeps [clientMessageId] for a retry of the same text, so it is saved and charged once.
  /// Shows nothing itself: the status viewer tells the listener.
  Future<StatusReplyOutcome> sendStatusReply({
    required String stationId,
    required String statusId,
    required String text,
    required String clientMessageId,
  }) async {
    try {
      final response = await _postWithOneRetry(ApiEndpoints.messageSend, {
        'stationId': stationId,
        'content': text,
        'mediaType': 'text',
        'clientMessageId': clientMessageId,
        'replyToStatus': statusId,
      });
      final data = ApiService.handleResponse(response)['data'];
      final balance = data['remainingBalance'];
      if (balance is num) remainingMessages.value = balance.toInt();
      final message = MessageModel.fromJson(Map<String, dynamic>.from(data['message'] as Map));
      if (activeStationId.value == stationId && !messages.any((m) => m.id == message.id)) {
        messages.add(message);
        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      }
      _updateConversationLastMessage(message);
      return StatusReplyOutcome.sent;
    } catch (e) {
      debugPrint('Error sending status reply: $e');
      final reason = e.toString();
      if (_isNetworkProblem(e)) return StatusReplyOutcome.unconfirmed;
      if (reason.contains('Insufficient credits')) {
        unawaited(fetchCreditBalance());
        return StatusReplyOutcome.noCredits;
      }
      if (reason.contains('No active show')) return StatusReplyOutcome.offAir;
      if (e is ApiException && (e.code ?? '').startsWith('STATUS_')) return StatusReplyOutcome.unavailable;
      return StatusReplyOutcome.failed;
    }
  }

  /// Channels always allow messages; a station only during a live show. When the show state could not be
  /// checked (no network) the attempt is allowed: the server decides, and a failure can be retried.
  bool get _showAllowsMessaging {
    final show = ShowService.to;
    return show.isChannel.value || show.isActive.value || show.fetchFailed.value;
  }

  void _failBubble(String id) {
    final idx = messages.indexWhere((m) => m.id == id);
    if (idx != -1) {
      messages[idx] = messages[idx].copyWith(isFailed: true, isUploading: false);
    }
  }

  String _newClientMessageId() => newClientMessageId();

  static String newClientMessageId() {
    final random = Random.secure();
    final suffix = List.generate(12, (_) => random.nextInt(36).toRadixString(36)).join();
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-$suffix';
  }

  /// POSTs once more when the first attempt got no response (timeout or dropped connection).
  /// Server errors (4xx/5xx) are not repeated: those did get an answer.
  Future<http.Response> _postWithOneRetry(String endpoint, Map<String, dynamic> body) async {
    try {
      return await ApiService.post(endpoint, body);
    } catch (e) {
      if (!_isNetworkProblem(e)) rethrow;
      await Future.delayed(const Duration(seconds: 2));
      return ApiService.post(endpoint, body);
    }
  }

  /// WhatsApp-style: show pending voice bubble immediately, then upload + send.
  /// Asked BEFORE a voice note is recorded, so nobody talks for a minute and then hears "show offline".
  bool canRecordVoiceNote() {
    if (activeStationId.value.isEmpty) {
      Get.snackbar('Chat not ready', 'Please close this chat and open it again.');
      return false;
    }
    if (!_showAllowsMessaging) {
      Get.snackbar(
        'Show Offline',
        'Messaging is only available during live shows.',
      );
      return false;
    }
    if (remainingMessages.value <= 0) {
      showQuotaModal();
      return false;
    }
    return true;
  }

  /// The recording file belongs to the chat from here on: it is kept until the note is sent (retry needs it, and
  /// the sender replays it from the phone), and deleted when a failed note is thrown away.
  Future<void> sendVoiceNote(File file, int durationSeconds, {List<double>? waveform}) async {
    if (!_showAllowsMessaging) {
      Get.snackbar(
        'Show Offline',
        'Messaging is only available during live shows.',
      );
      _deleteLocalFile(file.path);
      return;
    }
    if (remainingMessages.value <= 0) {
      showQuotaModal();
      _deleteLocalFile(file.path);
      return;
    }

    final tempId = 'temp_vn_${DateTime.now().millisecondsSinceEpoch}';
    final stationId = activeStationId.value; // the chat this note was recorded in: it stays attached to the upload
    final pending = MessageModel(
      id: tempId,
      conversationId: stationId,
      senderId: 'user',
      mediaType: 'audio',
      audioDuration: durationSeconds,
      waveform: waveform,
      localAudioPath: file.path,
      timestamp: DateTime.now(),
      isSentByMe: true,
      isUploading: true,
    );
    messages.add(pending);
    _pendingSendIds.add(tempId);
    _updateConversationLastMessage(pending);
    scrollToBottom(animated: true);

    await _uploadAndSendVoice(tempId, file, durationSeconds, waveform, stationId);
  }

  void _deleteLocalFile(String? path) {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  Future<void> _uploadAndSendVoice(
    String tempId,
    File file,
    int durationSeconds,
    List<double>? waveform,
    String stationId,
  ) async {
    try {
      final audioUrl = await uploadAudio(file);
      if (audioUrl == null) {
        // uploadAudio already told the user why
        _pendingSendIds.remove(tempId);
        _failBubble(tempId);
        _tellIfNotOpen(stationId, 'voice note');
        return;
      }
      final outcome = await sendMessage(
        audioUrl: audioUrl,
        audioDuration: durationSeconds,
        waveform: waveform,
        pendingId: tempId,
        stationId: stationId,
      );
      // Blocked (show ended / no credits / chat not ready) or failed: never leave the bubble spinning
      if (outcome != SendOutcome.sent) {
        _pendingSendIds.remove(tempId);
        _failBubble(tempId);
      }
    } catch (e) {
      debugPrint('sendVoiceNote error: $e');
      _pendingSendIds.remove(tempId);
      _failBubble(tempId);
      Get.snackbar('Error', 'Could not send voice note. Tap it to try again.');
    }
  }

  /// A background upload failed and its bubble is in a chat that is not on screen: say so (it cannot be retried from here)
  void _tellIfNotOpen(String stationId, String what) {
    if (activeStationId.value == stationId) return;
    final name = conversations.firstWhereOrNull((c) => c.stationId == stationId)?.stationName ?? 'that station';
    Get.snackbar('Not sent', 'Your $what to $name was not sent. Open that chat and send it again.');
  }

  /// Tap on a failed bubble: send it again (same id, so a send that actually arrived is not duplicated).
  Future<void> retryMessage(MessageModel failed) async {
    if (!failed.isFailed) return;
    final idx = messages.indexWhere((m) => m.id == failed.id);
    if (idx == -1) return;

    // A voice note whose file never uploaded starts from the upload again
    final localPath = failed.localAudioPath;
    if (localPath != null && (failed.audioUrl == null || failed.audioUrl!.isEmpty)) {
      final file = File(localPath);
      if (!file.existsSync()) {
        Get.snackbar('Voice note', 'The recording is no longer on this phone. Please record it again.');
        return;
      }
      messages[idx] = failed.copyWith(isFailed: false, isUploading: true);
      _pendingSendIds.add(failed.id);
      await _uploadAndSendVoice(failed.id, file, failed.audioDuration ?? 0, failed.waveform, failed.conversationId);
      return;
    }

    await sendMessage(
      retryOfId: failed.id,
      retryText: failed.text ?? '',
      imageUrl: failed.imageUrl,
      audioUrl: failed.audioUrl,
      stickerUrl: failed.stickerUrl,
      audioDuration: failed.audioDuration,
    );
  }

  /// Remove a message that never reached the server.
  void discardFailedMessage(String id) {
    final idx = messages.indexWhere((m) => m.id == id && m.isFailed);
    if (idx != -1) _deleteLocalFile(messages[idx].localAudioPath);
    messages.removeWhere((m) => m.id == id && m.isFailed);
    _pendingSendIds.remove(id);
    _clientIds.remove(id);
  }

  Future<bool> editMessage(String messageId, String newContent) async {
    try {
      final response = await ApiService.patch(
        ApiEndpoints.messageEdit(messageId),
        {'content': newContent},
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final idx = messages.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          messages[idx] = messages[idx].copyWith(
            text: newContent,
            isEdited: true,
          );
        }
        return true;
      }
      Get.snackbar('Error', result['message'] ?? 'Failed to edit message');
      return false;
    } catch (e) {
      debugPrint('Error editing message: $e');
      Get.snackbar('Error', 'Failed to edit message.');
      return false;
    }
  }

  Future<bool> deleteMessageForMe(String messageId) async {
    try {
      final response = await ApiService.patch(
        ApiEndpoints.messageDeleteForMe(messageId),
        {},
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        messages.removeWhere((m) => m.id == messageId);
        return true;
      }
      Get.snackbar('Error', result['message'] ?? 'Failed to delete message');
      return false;
    } catch (e) {
      debugPrint('Error deleting message for me: $e');
      Get.snackbar('Error', 'Failed to delete message.');
      return false;
    }
  }

  Future<bool> deleteMessageForEveryone(String messageId) async {
    try {
      final response = await ApiService.patch(
        ApiEndpoints.messageDeleteForEveryone(messageId),
        {},
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final idx = messages.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          messages[idx] = messages[idx].copyWith(
            deletedForEveryone: true,
            text: null,
            imageUrl: null,
            audioUrl: null,
            stickerUrl: null,
            mediaType: 'text',
          );
        }
        return true;
      }
      Get.snackbar('Error', result['message'] ?? 'Failed to delete message');
      return false;
    } catch (e) {
      debugPrint('Error deleting message for everyone: $e');
      Get.snackbar('Error', 'Failed to delete message.');
      return false;
    }
  }

  Future<String?> uploadImage(File file) async {
    try {
      final response = await ApiService.uploadFile(
        ApiEndpoints.messageUploadImage,
        file,
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        return result['data']['imageUrl'] as String?;
      }
    } catch (e) {
      debugPrint('Error uploading image: $e');
      Get.snackbar('Error', 'Failed to upload image.');
    }
    return null;
  }

  Future<String?> uploadAudio(File file) async {
    try {
      final response = await ApiService.uploadFile(
        ApiEndpoints.messageUploadAudio,
        file,
        fieldName: 'audio',
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        return result['data']['audioUrl'] as String?;
      }
    } catch (e) {
      debugPrint('Error uploading audio: $e');
      Get.snackbar('Error', 'Failed to upload voice note. Tap it to try again.');
    }
    return null;
  }

  void _updateConversationLastMessage(MessageModel message) {
    final previewText = (message.text != null && message.text!.trim().isNotEmpty)
        ? message.text!
        : (message.audioUrl != null && message.audioUrl!.isNotEmpty)
            ? '🎤 Voice note'
            : (message.imageUrl != null && message.imageUrl!.isNotEmpty)
                ? '📷 Photo'
                : (message.stickerUrl != null && message.stickerUrl!.isNotEmpty)
                    ? 'Sticker'
                    : '[Message]';

    final convIndex = conversations.indexWhere(
      (c) => c.stationId == message.conversationId,
    );
    if (convIndex != -1) {
      // Update existing conversation
      conversations[convIndex] = conversations[convIndex].copyWith(
        lastMessage: previewText,
        lastMessageTime: message.timestamp,
      );
      // Move to top
      final conv = conversations.removeAt(convIndex);
      conversations.insert(0, conv);
    } else if (message.conversationId.isNotEmpty) {
      if (message.conversationId == activeStationId.value) {
        // First message of a brand-new conversation that is open right now: its details are the active chat's
        final stationId = message.conversationId;
        final newConversation = ConversationModel(
          id: stationId,
          stationId: stationId,
          stationName: activeStationName.value,
          stationLogo: activeStationLogo.value.isNotEmpty ? activeStationLogo.value : null,
          isActive: activeStationActive.value,
          lastMessage: previewText,
          lastMessageTime: message.timestamp,
          unreadCount: 0,
          msisdn: activeMsisdn.value,
        );
        conversations.insert(0, newConversation);
        if (conversationsState.value != LoadState.loaded) {
          conversationsState.value = LoadState.loaded;
        }
      } else {
        // A message for a station we have not loaded (page 2 of the list, or new): never borrow the open chat's
        // name and logo for it. Ask the server for the real row instead.
        _scheduleConversationsRefresh();
      }
    }
  }

  void showQuotaModal({String? message}) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1D2E),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF00B4F5).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Color(0xFF00B4F5),
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Studio Credits Left',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message ??
                    (AppFeatures.paymentsEnabled
                        ? 'You\'ve used all your Studio Credits.\nTop-up to keep messaging and calling.'
                        : 'You\'ve used all your Studio Credits.\nContact StudioPass support to get more.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              if (AppFeatures.paymentsEnabled)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    Get.toNamed('/profile/subscriptions');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B4F5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Top-up Now',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Get.back(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
