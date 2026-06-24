import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/models/conversation_model.dart';
import 'package:studiopass/core/models/message_model.dart';

class ChatController extends GetxController {
  var conversations = <ConversationModel>[].obs;
  var messages = <MessageModel>[].obs;
  var selectedTab = 0.obs; // 0=All, 1=Unread, 2=Favourites
  var activeConversationId = ''.obs;
  var remainingMessages = 5.obs;
  var isLoading = false.obs;
  var isSending = false.obs;
  var isSearchOpen = false.obs;
  var searchQuery = ''.obs;

  final messageController = TextEditingController();
  final searchController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    loadDemoConversations();
  }

  @override
  void onClose() {
    messageController.dispose();
    searchController.dispose();
    super.onClose();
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

  void loadDemoConversations() {
    final now = DateTime.now();
    conversations.value = [
      ConversationModel(
        id: '1',
        stationId: 's1',
        stationName: 'RADIO SIMBA',
        isVerified: true,
        isOnline: true,
        lastMessage: 'Hello Simba crew i am a big fan of your content and i want to comme...',
        lastMessageTime: now.subtract(const Duration(minutes: 30)),
        unreadCount: 246,
        isFavourite: true,
        remainingMessages: 5,
      ),
      ConversationModel(
        id: '2',
        stationId: 's2',
        stationName: 'CBS',
        isVerified: true,
        isOnline: false,
        lastMessage: 'Hello Simba crew i am a big fan of your content and i want to comme...',
        lastMessageTime: now.subtract(const Duration(hours: 1)),
        unreadCount: 246,
        isFavourite: true,
        remainingMessages: 3,
      ),
      ConversationModel(
        id: '3',
        stationId: 's3',
        stationName: 'RADIO SIMBA',
        isVerified: true,
        isOnline: true,
        lastMessage: 'Hello Simba crew i am a big fan of your content and i want to comme...',
        lastMessageTime: now.subtract(const Duration(hours: 2)),
        unreadCount: 246,
        isFavourite: false,
        remainingMessages: 5,
      ),
      ConversationModel(
        id: '4',
        stationId: 's4',
        stationName: 'RADIO SIMBA',
        isVerified: true,
        isOnline: false,
        lastMessage: 'Hello Simba crew i am a big fan of your content and i want to comme...',
        lastMessageTime: now.subtract(const Duration(hours: 3)),
        unreadCount: 246,
        isFavourite: false,
        remainingMessages: 2,
      ),
      ConversationModel(
        id: '5',
        stationId: 's5',
        stationName: 'CBS',
        isVerified: true,
        isOnline: true,
        lastMessage: 'Hello Simba crew i am a big fan of your content and i want to comme...',
        lastMessageTime: now.subtract(const Duration(hours: 4)),
        unreadCount: 246,
        isFavourite: true,
        remainingMessages: 5,
      ),
      ConversationModel(
        id: '6',
        stationId: 's6',
        stationName: 'RADIO SIMBA',
        isVerified: true,
        isOnline: false,
        lastMessage: 'Hello Simba crew i am a big fan of your content and i want to comme...',
        lastMessageTime: now.subtract(const Duration(hours: 5)),
        unreadCount: 246,
        isFavourite: false,
        remainingMessages: 0,
      ),
    ];
  }

  void loadDemoMessages(String conversationId) {
    final now = DateTime.now();
    messages.value = [
      MessageModel(
        id: 'm1',
        conversationId: conversationId,
        senderId: 'station',
        text: 'Hi! I saw your job posting. I have 5 years of experience in kitchen repairs.',
        timestamp: now.subtract(const Duration(minutes: 50)),
        isSentByMe: false,
      ),
      MessageModel(
        id: 'm2',
        conversationId: conversationId,
        senderId: 'me',
        text: 'That sounds great! Can you come by tomorrow to take a look?',
        timestamp: now.subtract(const Duration(minutes: 48)),
        isRead: true,
        isSentByMe: true,
      ),
      MessageModel(
        id: 'm3',
        conversationId: conversationId,
        senderId: 'station',
        text: 'Yes, I can be there around 2 PM. What\'s the address?',
        timestamp: now.subtract(const Duration(minutes: 45)),
        isSentByMe: false,
      ),
      MessageModel(
        id: 'm4',
        conversationId: conversationId,
        senderId: 'me',
        text: '123 Main Street, Apartment 4B. Looking forward to seeing you!',
        timestamp: now.subtract(const Duration(minutes: 44)),
        isRead: true,
        isSentByMe: true,
      ),
      MessageModel(
        id: 'm5',
        conversationId: conversationId,
        senderId: 'station',
        text: 'Perfect! See you tomorrow at 2 PM 👍',
        timestamp: now.subtract(const Duration(minutes: 42)),
        isSentByMe: false,
      ),
    ];

    final conv = conversations.firstWhereOrNull((c) => c.id == conversationId);
    remainingMessages.value = conv?.remainingMessages ?? 5;
  }

  void changeTab(int index) {
    selectedTab.value = index;
  }

  void openConversation(String conversationId) {
    activeConversationId.value = conversationId;
    loadDemoMessages(conversationId);
    Get.toNamed('/chat/$conversationId');
  }

  void sendMessage({String? imageUrl}) {
    final text = messageController.text.trim();
    if (text.isEmpty && imageUrl == null) return;
    if (remainingMessages.value <= 0) {
      _showQuotaModal();
      return;
    }

    final now = DateTime.now();
    final newMessage = MessageModel(
      id: 'm${messages.length + 1}',
      conversationId: activeConversationId.value,
      senderId: 'me',
      text: text.isNotEmpty ? text : null,
      imageUrl: imageUrl,
      timestamp: now,
      isRead: false,
      isSentByMe: true,
    );

    messages.add(newMessage);
    remainingMessages.value--;
    messageController.clear();

    // Update conversation last message
    final convIndex = conversations.indexWhere(
      (c) => c.id == activeConversationId.value,
    );
    if (convIndex != -1) {
      conversations[convIndex] = conversations[convIndex].copyWith(
        lastMessage: text.isNotEmpty ? text : '[Image]',
        lastMessageTime: now,
        remainingMessages: remainingMessages.value,
      );
    }
  }

  void _showQuotaModal() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1D2E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Remaining messages: ${remainingMessages.value}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Remaining Calls: 0',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Top-up Subscription?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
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
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Top-up',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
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
