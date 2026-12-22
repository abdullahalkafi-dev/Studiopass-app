import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/features/support/controllers/support_controller.dart';
import 'package:studiopass/features/support/models/support_model.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';

/// VA1: Customer care in the client's chat style: glass chat header (headphones circle,
/// "Customer care" + verified, ticket line), glass incoming bubbles, deep-blue own bubbles,
/// glass footer with a rounded input and #00B4F5 round send button.
class SupportChatScreen extends StatelessWidget {
  const SupportChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SupportController());
    final colors = AppColorScheme.of(context);

    return VaScaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(66.h),
        child: _buildHeader(context, controller),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final conv = controller.activeConversation.value;

        // No active ticket: start a new support ticket
        if (conv == null || conv.status == 'CLOSED') {
          return _buildStartNewTicketView(context, controller);
        }

        // Active conversation
        return Column(
          children: [
            Expanded(
              child: controller.messages.isEmpty
                  ? Center(
                      child: Text(
                        'No messages yet. Send a message to get help.',
                        style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                      ),
                    )
                  : ListView.builder(
                      controller: controller.scrollController,
                      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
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

  Widget _buildHeader(BuildContext context, SupportController controller) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: dark
            ? null
            : const LinearGradient(colors: [Color(0x99FFFFFF), Color(0xF0DEF3FF)], begin: Alignment(-1, -0.4), end: Alignment(1, 0.4)),
        color: dark ? const Color(0xF7101417) : null,
        border: Border(bottom: BorderSide(color: dark ? const Color(0xFF2B3035) : Colors.white)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10.w, 6.h, 16.w, 6.h),
          child: Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Get.back(),
                child: Padding(
                  padding: EdgeInsets.all(8.r),
                  child: Icon(LucideIcons.arrowLeft, color: colors.textPrimary, size: 22.r, semanticLabel: 'Back'),
                ),
              ),
              SizedBox(width: 4.w),
              Container(
                width: 42.r,
                height: 42.r,
                decoration: vaIconTile(context),
                child: Icon(LucideIcons.headphones, color: colors.accentText, size: 21.r),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Obx(() {
                  final conv = controller.activeConversation.value;
                  final open = conv != null && conv.status != 'CLOSED';
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Customer care',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppFonts.display,
                                color: colors.textPrimary,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          SizedBox(width: 5.w),
                          Icon(Icons.verified, color: const Color(0xFF009FEB), size: 16.r),
                        ],
                      ),
                      SizedBox(height: 1.h),
                      Text(
                        open ? 'Ticket ${conv.ticketId} \u00b7 ${conv.status}' : 'StudioPass support',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStartNewTicketView(BuildContext context, SupportController controller) {
    final initController = TextEditingController();
    final colors = AppColorScheme.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(19.w, 16.h, 19.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting bubble, like the client's first support message
          Container(
            padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
            decoration: _incomingBubble(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How can we help you?',
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Our customer care team is available to assist you.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 14.sp, height: 1.35),
                ),
              ],
            ),
          ),
          SizedBox(height: 22.h),
          Text(
            'Describe your issue or question',
            style: TextStyle(color: colors.textPrimary, fontSize: 15.sp, fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 10.h),
          Container(
            decoration: vaGlass(context, radius: 18.r),
            child: TextField(
              controller: initController,
              maxLines: 4,
              style: TextStyle(color: colors.textPrimary, fontSize: 15.sp),
              decoration: InputDecoration(
                hintText: 'Type your message here...',
                hintStyle: TextStyle(color: colors.textSecondary, fontSize: 15.sp),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.all(14.r),
              ),
            ),
          ),
          SizedBox(height: 20.h),
          GestureDetector(
            onTap: () {
              if (initController.text.trim().isNotEmpty) {
                controller.startNewTicket(initController.text);
              } else {
                Get.snackbar('Message Required', 'Please type a message before submitting.');
              }
            },
            child: Container(
              height: 50.h,
              decoration: BoxDecoration(
                gradient: AppColors.ctaGradient,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [BoxShadow(color: Color(0x23EE3753), blurRadius: 16, offset: Offset(0, 6))],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Obx(() => controller.isSending.value
                      ? SizedBox(
                          width: 20.r,
                          height: 20.r,
                          child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Start support ticket',
                          style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.w500),
                        )),
                  Positioned(
                    bottom: 6.h,
                    child: Container(
                      width: 36.w,
                      height: 3.h,
                      decoration: BoxDecoration(
                        gradient: AppColors.fireGradient,
                        borderRadius: BorderRadius.circular(3.r),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Client incoming bubble: white 60% glass with a white edge (dark: #20272B)
  BoxDecoration _incomingBubble(BuildContext context, {BorderRadius? radius}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: dark ? const Color(0xF520272B) : const Color(0x99FFFFFF),
      borderRadius: radius ?? BorderRadius.circular(18.r),
      border: Border.all(color: dark ? const Color(0x14FFFFFF) : Colors.white),
      boxShadow: const [BoxShadow(color: Color(0x0A13355C), blurRadius: 6, offset: Offset(0, 1))],
    );
  }

  Widget _buildMessageBubble(BuildContext context, SupportMessage msg, bool isUser) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.only(
      topLeft: Radius.circular(18.r),
      topRight: Radius.circular(18.r),
      bottomLeft: Radius.circular(isUser ? 18.r : 6.r),
      bottomRight: Radius.circular(isUser ? 6.r : 18.r),
    );
    return Container(
      margin: EdgeInsets.only(bottom: 9.h),
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 10.h),
        decoration: isUser
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? const [Color(0xFF006997), Color(0xFF00547D)]
                      : const [Color(0xEE0273A5), Color(0xE606457B)],
                ),
                borderRadius: radius,
                border: Border.all(color: const Color(0x4432BFEA)),
              )
            : _incomingBubble(context, radius: radius),
        child: Column(
          crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Text(
                msg.senderName ?? 'Customer Support Agent',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: colors.accentText),
              ),
              SizedBox(height: 3.h),
            ],
            if (msg.message.isNotEmpty)
              Text(
                msg.message,
                style: TextStyle(
                  fontSize: 15.sp,
                  height: 1.35,
                  color: isUser ? Colors.white : colors.textPrimary,
                ),
              ),
            if (msg.attachments.isNotEmpty) ...[
              SizedBox(height: 6.h),
              ...msg.attachments.map((img) {
                final imgUrl = ApiEndpoints.minioImageUrl(img);
                return Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: AppNetworkImage(
                      url: imgUrl,
                      width: double.infinity,
                      height: 180.h,
                      fit: BoxFit.cover,
                      fallback: Icon(LucideIcons.imageOff, size: 36.r, color: colors.textSecondary),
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
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() => Container(
          padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 8.h),
          decoration: BoxDecoration(
            gradient: dark
                ? null
                : const LinearGradient(colors: [Color(0x99FFFFFF), Color(0xF0DEF3FF)], begin: Alignment(-1, -0.4), end: Alignment(1, 0.4)),
            color: dark ? const Color(0xF7101417) : null,
            border: Border(top: BorderSide(color: dark ? const Color(0xFF2B3035) : Colors.white)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.selectedImage.value != null)
                  Container(
                    margin: EdgeInsets.only(bottom: 8.h),
                    padding: EdgeInsets.all(4.r),
                    decoration: vaGlass(context, radius: 14.r, shadow: false),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10.r),
                          child: Image.file(
                            controller.selectedImage.value,
                            width: 50.r,
                            height: 50.r,
                            fit: BoxFit.cover,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text('Image attached',
                            style: TextStyle(color: colors.textPrimary, fontSize: 13.sp, fontWeight: FontWeight.w500)),
                        const Spacer(),
                        IconButton(
                          icon: Icon(LucideIcons.x, size: 18.r, color: AppColors.live),
                          onPressed: () => controller.clearImage(),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => controller.pickImage(),
                      child: Padding(
                        padding: EdgeInsets.all(8.r),
                        child: Icon(LucideIcons.image, color: colors.textSecondary, size: 22.r, semanticLabel: 'Attach image'),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Expanded(
                      child: Container(
                        height: 46.h,
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF1B2024) : const Color(0xCCF0F6FA),
                          borderRadius: BorderRadius.circular(23.r),
                        ),
                        child: TextField(
                          controller: controller.messageInputController,
                          style: TextStyle(color: colors.textPrimary, fontSize: 15.sp),
                          decoration: InputDecoration(
                            hintText: 'Type your reply...',
                            hintStyle: TextStyle(color: colors.textSecondary, fontSize: 15.sp),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Obx(() {
                      final isBusy = controller.isSending.value || controller.isCooldown.value;
                      return GestureDetector(
                        onTap: isBusy ? null : () => controller.sendMessage(),
                        child: Container(
                          width: 44.r,
                          height: 44.r,
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          child: isBusy
                              ? Padding(
                                  padding: EdgeInsets.all(13.r),
                                  child: const CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF021320)),
                                )
                              : Icon(LucideIcons.send, color: const Color(0xFF021320), size: 20.r, semanticLabel: 'Send'),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
        ));
  }
}
