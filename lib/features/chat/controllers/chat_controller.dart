import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/conversation_model.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/socket_service.dart';

class ChatController extends GetxController {
  var conversations = <ConversationModel>[].obs;
  var messages = <MessageModel>[].obs;
  var selectedTab = 0.obs;
  var activeStationId = ''.obs;
  var activeMsisdn = ''.obs;
  var remainingMessages = 0.obs;
  var isLoading = false.obs;
  var isSending = false.obs;
  var isSearchOpen = false.obs;
  var searchQuery = ''.obs;
  var currentPage = 1;
  var hasMore = true.obs;

  final messageController = TextEditingController();
  final searchController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _connectSocket();
    fetchCreditBalance();
    fetchConversations();
  }

  @override
  void onClose() {
    messageController.dispose();
    searchController.dispose();
    SocketService.disconnect();
    super.onClose();
  }

  void _connectSocket() {
    SocketService.connect();
    SocketService.onNewMessage.listen((data) {
      final messageData = data['message'];
      if (messageData != null) {
        final newMessage = MessageModel.fromJson(messageData);
        if (newMessage.conversationId == activeStationId.value) {
          messages.add(newMessage);
        }
        _updateConversationLastMessage(newMessage);
      }
    });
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
    }
  }

  Future<void> fetchConversations() async {
    isLoading.value = true;
    try {
      final response = await ApiService.get('${ApiEndpoints.messageThreads}?page=1&limit=50');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final data = result['data'];
        if (data is List) {
          conversations.value = data
              .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('Error fetching conversations: $e');
    } finally {
      isLoading.value = false;
    }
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
        if (data is List) {
          messages.value = data
              .map((e) => MessageModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void openConversation(String stationId, String msisdn, String stationName) {
    activeStationId.value = stationId;
    activeMsisdn.value = msisdn;
    messages.clear();
    SocketService.joinStation(stationId);
    fetchMessages(stationId, msisdn);
    Get.toNamed('/chat/$stationId');
  }

  Future<void> sendMessage({String? imageUrl}) async {
    final text = messageController.text.trim();
    if (text.isEmpty && imageUrl == null) return;

    if (remainingMessages.value <= 0) {
      _showQuotaModal();
      return;
    }

    isSending.value = true;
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
          messages.add(newMessage);
          _updateConversationLastMessage(newMessage);
        }
        if (newBalance != null) {
          remainingMessages.value = newBalance;
        }
        messageController.clear();
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      Get.snackbar('Error', 'Failed to send message. Please try again.',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSending.value = false;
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
      Get.snackbar('Error', 'Failed to upload image.',
          snackPosition: SnackPosition.BOTTOM);
    }
    return null;
  }

  void _updateConversationLastMessage(MessageModel message) {
    final convIndex = conversations.indexWhere(
      (c) => c.stationId == message.conversationId,
    );
    if (convIndex != -1) {
      conversations[convIndex] = conversations[convIndex].copyWith(
        lastMessage: message.text ?? '[Image]',
        lastMessageTime: message.timestamp,
      );
      // Move to top
      final conv = conversations.removeAt(convIndex);
      conversations.insert(0, conv);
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
