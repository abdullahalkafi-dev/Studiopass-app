import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
  var activeStationId = ''.obs;
  var activeMsisdn = ''.obs;
  var activeStationName = ''.obs;
  var activeStationLogo = ''.obs;
  var activeStationVerified = false.obs;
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
    _connectSocket();
    _setupShowListener();
    fetchCreditBalance();
    fetchConversations();

    // Refresh conversations when chat tab becomes active
    final mainController = Get.find<MainController>();
    ever(mainController.selectedIndex, (int index) {
      if (index == 1) {
        // Chat tab selected — refresh conversations
        refreshConversations();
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
    scrollController.dispose();
    super.onClose();
  }

  void _setupShowListener() {
    _showWorker = ever(ShowService.to.isActive, (bool active) {
      if (activeStationId.value.isEmpty) return;
      if (ShowService.to.wasStoppedManually) return;
      if (active) {
        // Show started — refetch messages and credits
        Get.snackbar(
          'Show Started',
          '${ShowService.to.showName ?? "Show"} is now live!',

          duration: const Duration(seconds: 3),
          backgroundColor: const Color(0xFF00B2FF).withValues(alpha: 0.9),
          colorText: Colors.white,
        );
        _refreshCurrentChat();
      } else {
        // Show ended
        Get.snackbar(
          'Show Ended',
          'Messaging resumes when the next show starts.',

          duration: const Duration(seconds: 5),
          backgroundColor: Colors.orange.withValues(alpha: 0.9),
          colorText: Colors.white,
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
      final messageData = data['message'];
      if (messageData != null) {
        final newMessage = MessageModel.fromJson(messageData);
        if (newMessage.conversationId == activeStationId.value) {
          // Deduplicate: skip if message ID already exists in the list
          final alreadyExists = messages.any((m) => m.id == newMessage.id);
          if (!alreadyExists) {
            messages.add(newMessage);
            scrollToBottom(animated: true);
          }
        }
        _updateConversationLastMessage(newMessage);

        // If station replied, decrement unread count on the conversation
        if (newMessage.senderId == 'station') {
          _decrementUnreadCount(newMessage.conversationId);
        }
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

  List<ConversationModel> get filteredConversations {
    List<ConversationModel> result;
    switch (selectedTab.value) {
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

  void toggleSearch() {
    isSearchOpen.value = !isSearchOpen.value;
    if (!isSearchOpen.value) {
      searchQuery.value = '';
      searchController.clear();
    }
  }

  void changeTab(int index) {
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
    await fetchMessages(activeStationId.value, activeMsisdn.value);
    await fetchCreditBalance();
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
    // Ensure socket is connected before joining station room
    SocketService.connect();
    SocketService.joinStation(stationId);
    ShowService.to.startTracking(stationId);
    if (msisdn.isNotEmpty) {
      fetchMessages(stationId, msisdn);
    }
    Get.toNamed('/chat/$stationId');
  }

  void openStationChat(String stationId, String stationName, String? stationLogo, bool isVerified) {
    // Leave previous station room if any
    if (activeStationId.value.isNotEmpty) {
      SocketService.leaveStation(activeStationId.value);
    }
    ShowService.to.stopTracking();
    activeStationId.value = stationId;
    activeStationName.value = stationName;
    activeStationLogo.value = stationLogo ?? '';
    activeStationVerified.value = isVerified;
    messages.clear();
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

  Future<void> sendMessage({String? imageUrl}) async {
    final text = messageController.text.trim();
    if (text.isEmpty && imageUrl == null) return;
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
    try {
      final body = <String, dynamic>{
        'stationId': activeStationId.value,
      };
      if (text.isNotEmpty) body['content'] = text;
      if (imageUrl != null) body['imageUrl'] = imageUrl;

      final response = await ApiService.post(ApiEndpoints.messageSend, body);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final messageData = result['data']['message'];
        final newBalance = result['data']['remainingBalance'];
        if (messageData != null) {
          final newMessage = MessageModel.fromJson(messageData);
          final alreadyExists = messages.any((m) => m.id == newMessage.id);
          if (!alreadyExists) {
            messages.add(newMessage);
          }
          _updateConversationLastMessage(newMessage);
          scrollToBottom(animated: true);
        }
        if (newBalance != null) {
          remainingMessages.value = newBalance;
        }
        messageController.clear();
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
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
      // 2-second cooldown delay to prevent double-clicks
      Future.delayed(const Duration(seconds: 2), () {
        isCooldown.value = false;
      });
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

  void _updateConversationLastMessage(MessageModel message) {
    final convIndex = conversations.indexWhere(
      (c) => c.stationId == message.conversationId,
    );
    if (convIndex != -1) {
      // Update existing conversation
      conversations[convIndex] = conversations[convIndex].copyWith(
        lastMessage: message.text ?? '[Image]',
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
        isVerified: activeStationVerified.value,
        lastMessage: message.text ?? '[Image]',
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
