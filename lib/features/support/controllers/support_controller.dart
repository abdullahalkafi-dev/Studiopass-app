import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/features/support/models/support_model.dart';
import 'package:studiopass/features/support/services/support_service.dart';

class SupportController extends GetxController {
  final SupportService _supportService = SupportService();

  final Rx<SupportConversation?> activeConversation = Rx<SupportConversation?>(null);
  final RxList<SupportMessage> messages = <SupportMessage>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSending = false.obs;
  final RxBool isCooldown = false.obs;

  final TextEditingController messageInputController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  StreamSubscription? _socketSubscription;

  @override
  void onInit() {
    super.onInit();
    _bootstrapFromArguments();

    // Listen to real-time socket messages from Customer Care agents
    _socketSubscription = SocketService.onSupportMessage.listen((data) {
      if (data.isNotEmpty) {
        final newMsg = SupportMessage.fromJson(data);
        if (activeConversation.value != null &&
            newMsg.conversationId == activeConversation.value!.id) {
          if (!messages.any((m) => m.id == newMsg.id)) {
            messages.add(newMsg);
            _scrollToBottom();
          }
        }
      }
    });
  }

  Future<void> _bootstrapFromArguments() async {
    String? targetConvId = Get.parameters['conversationId'];
    final args = Get.arguments;
    if (targetConvId == null || targetConvId.isEmpty) {
      if (args is Map) {
        targetConvId = args['conversationId']?.toString();
      } else if (args is String && args.isNotEmpty) {
        targetConvId = args;
      }
    }

    await loadActiveConversation();

    if (targetConvId != null &&
        targetConvId.isNotEmpty &&
        (activeConversation.value == null ||
            activeConversation.value!.id != targetConvId)) {
      await openConversationById(targetConvId);
    }
  }

  Future<void> openConversationById(String conversationId) async {
    isLoading.value = true;
    try {
      final result = await _supportService.getConversationWithMessages(conversationId);
      if (result.conversation != null) {
        if (activeConversation.value != null) {
          SocketService.leaveSupportConversation(activeConversation.value!.id);
        }
        activeConversation.value = result.conversation;
        messages.assignAll(result.messages);
        SocketService.joinSupportConversation(conversationId);
      }
    } finally {
      isLoading.value = false;
      _scrollToBottom();
    }
  }

  @override
  void onClose() {
    if (activeConversation.value != null) {
      SocketService.leaveSupportConversation(activeConversation.value!.id);
    }
    _socketSubscription?.cancel();
    messageInputController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> loadActiveConversation() async {
    isLoading.value = true;
    try {
      final conv = await _supportService.getActiveConversation();
      activeConversation.value = conv;

      if (conv != null) {
        SocketService.joinSupportConversation(conv.id);
        await loadMessages(conv.id);
      }
    } finally {
      isLoading.value = false;
      _scrollToBottom();
    }
  }

  Future<void> loadMessages(String conversationId) async {
    final list = await _supportService.getMessages(conversationId);
    messages.assignAll(list);
    _scrollToBottom();
  }

  Future<void> startNewTicket(String initialMessageText) async {
    if (initialMessageText.trim().isEmpty) return;

    isSending.value = true;
    try {
      final result = await _supportService.createConversation(initialMessageText.trim());
      if (result != null) {
        final conv = result['conversation'] as SupportConversation;
        final msg = result['firstMessage'] as SupportMessage;

        activeConversation.value = conv;
        messages.assignAll([msg]);

        SocketService.joinSupportConversation(conv.id);
        messageInputController.clear();
        _scrollToBottom();
      } else {
        Get.snackbar('Error', 'Failed to start support ticket');
      }
    } finally {
      isSending.value = false;
    }
  }

  final Rx<dynamic> selectedImage = Rx<dynamic>(null);

  Future<void> pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    if (image != null) {
      selectedImage.value = File(image.path);
    }
  }

  void clearImage() {
    selectedImage.value = null;
  }

  Future<void> sendMessage() async {
    final text = messageInputController.text.trim();
    if ((text.isEmpty && selectedImage.value == null) || activeConversation.value == null) return;
    if (isSending.value || isCooldown.value) return;

    final convId = activeConversation.value!.id;
    isSending.value = true;
    isCooldown.value = true;
    final fileToUpload = selectedImage.value;
    messageInputController.clear();
    clearImage();

    try {
      final msg = await _supportService.sendMessage(convId, text, imageFile: fileToUpload);
      if (msg != null) {
        if (!messages.any((m) => m.id == msg.id)) {
          messages.add(msg);
        }
        _scrollToBottom();
      } else {
        Get.snackbar('Error', 'Failed to send message');
      }
    } finally {
      isSending.value = false;
      Future.delayed(const Duration(seconds: 1), () {
        isCooldown.value = false;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}
