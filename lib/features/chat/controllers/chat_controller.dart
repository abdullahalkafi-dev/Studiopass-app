import 'dart:async';
import 'dart:io';
import 'dart:math' show Random;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/conversation_model.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/features/main/controllers/main_controller.dart';

class ChatController extends GetxController {
  var conversations = <ConversationModel>[].obs;
  var messages = <MessageModel>[].obs;
  var selectedTab = 0.obs;
  late final PageController pageController;
  var activeStationId = ''.obs;
  var activeMsisdn = ''.obs;
  var activeStationName = ''.obs;
  var activeStationLogo = ''.obs;
  var activeStationActive = false.obs;
  var remainingMessages = 0.obs;
  var isLoading = false.obs;
  var isSending = false.obs;
  var isCooldown = false.obs;
  var isSearchOpen = false.obs;
  var searchQuery = ''.obs;
  var currentPage = 1;
  var hasMore = true.obs;

  final messageController = TextEditingController();
  final searchController = TextEditingController();
  final scrollController = ScrollController();
  StreamSubscription? _socketSubscription;
  Worker? _showWorker;

  /// Temp ids of in-flight optimistic sends — ignore socket echoes for these
  final _pendingSendIds = <String>{};

  /// Last known live state for the open chat (null = first load this session)
  bool? _lastShowActive;

  void scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        if (animated) {
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          scrollController.jumpTo(scrollController.position.maxScrollExtent);
        }
      }
    });
  }

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: selectedTab.value);
    _connectSocket();
    _setupShowListener();
    fetchCreditBalance();
    fetchConversations();
    _cleanupOrphanedAudioFiles();

    // Refresh conversations when chat tab becomes active
    final mainController = Get.find<MainController>();
    ever(mainController.selectedIndex, (int index) {
      if (index == 1) {
        // Chat tab selected — refresh conversations
        refreshConversations();
      }
    });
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
    _socketSubscription?.cancel();
    _showWorker?.dispose();
    ShowService.to.stopTracking();
    // Leave station room but keep socket alive for real-time messages
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    pageController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  void _setupShowListener() {
    _showWorker = ever(ShowService.to.isActive, (bool active) {
      if (activeStationId.value.isEmpty) return;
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
          backgroundColor: const Color(0xFF00B2FF).withValues(alpha: 0.9),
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
          scrollToBottom(animated: true);
        }
      }
      _updateConversationLastMessage(newMessage);

      // If station replied, decrement unread count on the conversation
      if (newMessage.senderId == 'station') {
        _decrementUnreadCount(newMessage.conversationId);
      }
    });
  }

  void _decrementUnreadCount(String stationId) {
    final convIndex = conversations.indexWhere((c) => c.stationId == stationId);
    if (convIndex != -1 && conversations[convIndex].unreadCount > 0) {
      conversations[convIndex] = conversations[convIndex].copyWith(
        unreadCount: conversations[convIndex].unreadCount - 1,
      );
      conversations.refresh();
    }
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

  Future<void> fetchCreditBalance() async {
    try {
      final response = await ApiService.get(ApiEndpoints.creditBalance);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        remainingMessages.value = result['data']['balance'] ?? 0;
      }
    } catch (e) {
      debugPrint('Error fetching credit balance: $e');
      Get.snackbar(
        'Balance Error',
        'Could not fetch credit balance. Please check your connection.',

      );
    }
  }

  Future<void> fetchConversations() async {
    isLoading.value = true;
    try {
      final response = await ApiService.get('${ApiEndpoints.messageThreads}?page=$currentPage&limit=20');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final data = result['data'];
        if (data is List) {
          final newConversations = data
              .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
              .toList();
          if (currentPage == 1) {
            conversations.value = newConversations;
          } else {
            conversations.addAll(newConversations);
          }
          hasMore.value = newConversations.length >= 20;
        }
      }
    } catch (e) {
      debugPrint('Error fetching conversations: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMoreConversations() async {
    if (isLoading.value || !hasMore.value) return;
    currentPage++;
    await fetchConversations();
  }

  Future<void> refreshConversations() async {
    currentPage = 1;
    hasMore.value = true;
    await fetchConversations();
  }

  Future<void> refreshMessages() async {
    if (activeStationId.value.isEmpty) return;
    // Parallel — was sequential (2× RTT)
    await Future.wait([
      fetchMessages(activeStationId.value, activeMsisdn.value),
      fetchCreditBalance(),
    ]);
  }

  Future<void> fetchMessages(String stationId, String msisdn) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get(
        '${ApiEndpoints.messageThread}?stationId=$stationId&msisdn=$msisdn&page=1&limit=50',
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final data = result['data'];
        List<dynamic> messageList;
        if (data is List) {
          messageList = data;
        } else if (data is Map<String, dynamic> && data['messages'] is List) {
          messageList = data['messages'];
        } else {
          messageList = [];
        }
        messages.value = messageList
            .map((e) => MessageModel.fromJson(e as Map<String, dynamic>))
            .toList();
        scrollToBottom(animated: false);
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    } finally {
      isLoading.value = false;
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
    activeStationId.value = stationId;
    activeMsisdn.value = msisdn;
    activeStationName.value = stationName;
    messages.clear();
    _lastShowActive = null; // fresh open — no “Show Started” nag if already live
    // Ensure socket is connected before joining station room
    SocketService.connect();
    SocketService.joinStation(stationId);
    ShowService.to.startTracking(stationId);
    if (msisdn.isNotEmpty) {
      fetchMessages(stationId, msisdn);
    }
    Get.toNamed('/chat/$stationId');
  }

  void openStationChat(String stationId, String stationName, String? stationLogo, bool isActive) {
    // Leave previous station room if any
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    ShowService.to.stopTracking();
    activeStationId.value = stationId;
    activeStationName.value = stationName;
    activeStationLogo.value = stationLogo ?? '';
    activeStationActive.value = isActive;
    messages.clear();
    _lastShowActive = null; // fresh open — banner only when live
    // Ensure socket is connected before joining station room
    SocketService.connect();
    SocketService.joinStation(stationId);
    ShowService.to.startTracking(stationId);

    final existing = conversations.firstWhereOrNull(
      (c) => c.stationId == stationId,
    );
    if (existing != null) {
      activeMsisdn.value = existing.msisdn ?? '';
      fetchMessages(stationId, existing.msisdn ?? '');
    } else {
      // Fallback: use user's own phone number to open chat
      final userData = SharedPrefs.getUserData();
      final userPhone = userData?['phone'] as String? ?? '';
      activeMsisdn.value = userPhone;
      if (userPhone.isNotEmpty) {
        fetchMessages(stationId, userPhone);
      }
    }
    Get.toNamed('/chat/$stationId');
  }

  Future<void> sendMessage({
    String? imageUrl,
    String? audioUrl,
    String? stickerUrl,
    int? audioDuration,
    String? pendingId,
  }) async {
    final text = messageController.text.trim();
    final hasPendingVoice = pendingId != null;
    if (!hasPendingVoice &&
        text.isEmpty &&
        imageUrl == null &&
        audioUrl == null &&
        stickerUrl == null) {
      return;
    }
    if (isSending.value || isCooldown.value) return;

    if (!ShowService.to.isChannel.value && !ShowService.to.isActive.value) {
      Get.snackbar(
        'Show Offline',
        'Messaging is only available during live shows.',
      );
      return;
    }

    if (remainingMessages.value <= 0) {
      showQuotaModal();
      return;
    }

    isSending.value = true;
    isCooldown.value = true;

    // Instant optimistic message insertion (skip if voice pending bubble exists)
    final tempId = pendingId ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final mediaType = stickerUrl != null
        ? 'sticker'
        : (audioUrl != null
            ? 'audio'
            : (imageUrl != null ? 'image' : 'text'));
    if (!hasPendingVoice) {
      final optimisticMessage = MessageModel(
        id: tempId,
        conversationId: activeStationId.value,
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

      messages.add(optimisticMessage);
      _pendingSendIds.add(tempId);
      _updateConversationLastMessage(optimisticMessage);
      scrollToBottom(animated: true);
    } else {
      _pendingSendIds.add(tempId);
    }

    // Optimistic balance decrement and text clear
    if (remainingMessages.value > 0) {
      remainingMessages.value = remainingMessages.value - 1;
    }
    if (!hasPendingVoice) {
      messageController.clear();
    }

    try {
      final body = <String, dynamic>{
        'stationId': activeStationId.value,
      };
      if (text.isNotEmpty) body['content'] = text;
      if (imageUrl != null) body['imageUrl'] = imageUrl;
      if (audioUrl != null) body['audioUrl'] = audioUrl;
      if (stickerUrl != null) body['stickerUrl'] = stickerUrl;
      if (audioDuration != null) body['audioDuration'] = audioDuration;
      body['mediaType'] = mediaType;
      // One id per send attempt: if the response is lost the request is repeated with the SAME id and
      // the server returns the message it already saved, instead of saving (and charging) it twice.
      body['clientMessageId'] = _newClientMessageId();

      final response = await _postWithOneRetry(ApiEndpoints.messageSend, body);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final messageData = result['data']['message'];
        final newBalance = result['data']['remainingBalance'];
        if (messageData != null) {
          final newMessage = MessageModel.fromJson(messageData);
          // Register real id so socket echo (if it arrives later) is ignored
          _pendingSendIds.add(newMessage.id);
          final tempIdx = messages.indexWhere((m) => m.id == tempId);
          if (tempIdx != -1) {
            messages[tempIdx] = newMessage;
          } else {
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
          Future.delayed(const Duration(seconds: 2), () {
            _pendingSendIds.remove(newMessage.id);
          });
        }
        if (newBalance != null) {
          remainingMessages.value = newBalance;
        }
      } else {
        throw Exception(result['message'] ?? 'Failed to send message');
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      // Rollback optimistic balance and mark message failed
      remainingMessages.value = remainingMessages.value + 1;
      _pendingSendIds.remove(tempId);
      final tempIdx = messages.indexWhere((m) => m.id == tempId);
      if (tempIdx != -1) {
        messages[tempIdx] = messages[tempIdx].copyWith(
          isFailed: true,
          isUploading: false,
        );
      }

      final errorMsg = e.toString();
      String userMessage;
      if (errorMsg.contains('No active show')) {
        userMessage = 'No active show right now. Please try again during show hours.';
      } else if (errorMsg.contains('Insufficient credits')) {
        userMessage = 'You don\'t have enough credits. Top up to keep messaging.';
      } else {
        userMessage = 'Failed to send message. Please try again.';
      }
      Get.snackbar('Error', userMessage);
    } finally {
      isSending.value = false;
      // 1-second cooldown delay to prevent double-clicks
      Future.delayed(const Duration(seconds: 1), () {
        isCooldown.value = false;
      });
    }
  }

  String _newClientMessageId() {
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
      final lostResponse = e is TimeoutException || e is SocketException || e is http.ClientException;
      if (!lostResponse) rethrow;
      await Future.delayed(const Duration(seconds: 2));
      return ApiService.post(endpoint, body);
    }
  }

  /// WhatsApp-style: show pending voice bubble immediately, then upload + send.
  Future<void> sendVoiceNote(File file, int durationSeconds) async {
    if (isSending.value || isCooldown.value) return;

    if (!ShowService.to.isChannel.value && !ShowService.to.isActive.value) {
      Get.snackbar(
        'Show Offline',
        'Messaging is only available during live shows.',
      );
      return;
    }
    if (remainingMessages.value <= 0) {
      showQuotaModal();
      return;
    }

    final tempId = 'temp_vn_${DateTime.now().millisecondsSinceEpoch}';
    final pending = MessageModel(
      id: tempId,
      conversationId: activeStationId.value,
      senderId: 'user',
      mediaType: 'audio',
      audioDuration: durationSeconds,
      localAudioPath: file.path,
      timestamp: DateTime.now(),
      isSentByMe: true,
      isUploading: true,
    );
    messages.add(pending);
    _pendingSendIds.add(tempId);
    _updateConversationLastMessage(pending);
    scrollToBottom(animated: true);

    try {
      final audioUrl = await uploadAudio(file);
      if (audioUrl == null) {
        throw Exception('Upload failed');
      }
      await sendMessage(
        audioUrl: audioUrl,
        audioDuration: durationSeconds,
        pendingId: tempId,
      );
    } catch (e) {
      debugPrint('sendVoiceNote error: $e');
      final idx = messages.indexWhere((m) => m.id == tempId);
      if (idx != -1) {
        messages[idx] = messages[idx].copyWith(
          isFailed: true,
          isUploading: false,
        );
      }
      _pendingSendIds.remove(tempId);
      Get.snackbar('Error', 'Could not send voice note. Please try again.');
    }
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
      Get.snackbar('Error', 'Failed to upload voice note.');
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
      // Create new conversation entry if it doesn't exist in the list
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
                  color: const Color(0xFF00B2FF).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Color(0xFF00B2FF),
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Credits Left',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message ?? 'You\'ve used all your credits.\nTop-up to keep messaging and calling.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    Get.toNamed('/profile/subscriptions');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B2FF),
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
