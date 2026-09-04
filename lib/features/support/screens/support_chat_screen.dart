import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/features/support/controllers/support_controller.dart';
import 'package:studiopass/features/support/models/support_model.dart';

class SupportChatScreen extends StatelessWidget {
  const SupportChatScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SupportController());

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final conv = controller.activeConversation.value;
          if (conv != null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Customer Support',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Ticket: ${conv.ticketId} • ${conv.status}',
                  style: TextStyle(
                    fontSize: 11,
                    color: conv.status == 'CLOSED' ? Colors.red : Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            );
          }
          return const Text(
            'Customer Care',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          );
        }),
        elevation: 0.5,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final conv = controller.activeConversation.value;

        // NO ACTIVE TICKET — START NEW SUPPORT TICKET VIEW
        if (conv == null || conv.status == 'CLOSED') {
          return _buildStartNewTicketView(context, controller);
        }

        // ACTIVE CONVERSATION CHAT VIEW
        return Column(
          children: [
            Expanded(
              child: controller.messages.isEmpty
                  ? const Center(
                      child: Text(
                        'No messages yet. Send a message to get help.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      controller: controller.scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: controller.messages.length,
                      itemBuilder: (context, index) {
                        final msg = controller.messages[index];
                        final isUser = msg.senderRole == 'user';
                        return _buildMessageBubble(context, msg, isUser);
                      },
                    ),
            ),
            _buildChatInputArea(context, controller),
          ],
        );
      }),
    );
  }

  Widget _buildStartNewTicketView(BuildContext context, SupportController controller) {
    final initController = TextEditingController();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Theme.of(context).primaryColor,
                  child: const Icon(Icons.headset_mic, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How can we help you?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Our customer care team is available to assist you.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Describe your issue or question:',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: initController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Type your message here...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (initController.text.trim().isNotEmpty) {
                  controller.startNewTicket(initController.text);
                } else {
                  Get.snackbar('Message Required', 'Please type a message before submitting.');
                }
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Obx(() => controller.isSending.value
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text(
                      'Start Support Ticket',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, SupportMessage msg, bool isUser) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser
              ? Theme.of(context).primaryColor
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Text(
                msg.senderName ?? 'Customer Support Agent',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isUser ? Colors.white70 : Colors.grey[700],
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (msg.message.isNotEmpty)
              Text(
                msg.message,
                style: TextStyle(
                  fontSize: 13,
                  color: isUser ? Colors.white : null,
                ),
              ),
            if (msg.attachments != null && msg.attachments!.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...msg.attachments!.map((img) {
                final imgUrl = ApiEndpoints.minioImageUrl(img);
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      imgUrl,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChatInputArea(BuildContext context, SupportController controller) {
    return Obx(() => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.2))),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (controller.selectedImage.value != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          controller.selectedImage.value,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Image attached', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.red),
                        onPressed: () => controller.clearImage(),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_library),
                    color: Colors.grey[600],
                    onPressed: () => controller.pickImage(),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller.messageInputController,
                      decoration: const InputDecoration(
                        hintText: 'Type your reply...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                  Obx(() {
                    final isBusy = controller.isSending.value || controller.isCooldown.value;
                    return IconButton(
                      icon: isBusy
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).primaryColor,
                              ),
                            )
                          : const Icon(Icons.send),
                      color: Theme.of(context).primaryColor,
                      onPressed: isBusy ? null : () => controller.sendMessage(),
                    );
                  }),
                ],
              ),
            ],
          ),
        ));
  }

}
