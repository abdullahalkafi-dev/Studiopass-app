import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/chat_controller.dart';

class ChatInputBar extends GetView<ChatController> {
  const ChatInputBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      padding: EdgeInsets.only(
        left: 12.w,
        right: 12.w,
        top: 8.h,
        bottom: MediaQuery.of(context).viewInsets.bottom > 0
            ? 8.h
            : MediaQuery.of(context).padding.bottom + 8.h,
      ),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        border: Border(
          top: BorderSide(color: colors.border, width: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRemainingBar(colors),
          SizedBox(height: 8.h),
          _buildInputRow(context, colors),
        ],
      ),
    );
  }

  Widget _buildRemainingBar(dynamic colors) {
    return Obx(() {
      final remaining = controller.remainingMessages.value;
      return Row(
        children: [
          Text(
            'Remaining messages : ',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '$remaining',
            style: TextStyle(
              color: remaining > 0 ? AppColors.primary : AppColors.error,
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildInputRow(BuildContext context, dynamic colors) {
    return Row(
      children: [
        _buildAttachButton(context, colors),
        SizedBox(width: 8.w),
        Expanded(
          child: _buildTextField(colors),
        ),
        SizedBox(width: 8.w),
        _buildSendButton(),
      ],
    );
  }

  Widget _buildAttachButton(BuildContext context, dynamic colors) {
    return GestureDetector(
      onTap: () => _pickImage(context),
      child: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          color: colors.inputBackground,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.attach_file,
          color: colors.textSecondary,
          size: 20.r,
        ),
      ),
    );
  }

  Widget _buildTextField(dynamic colors) {
    return Obx(() {
      final hasMessages = controller.remainingMessages.value > 0;
      return Container(
        decoration: BoxDecoration(
          color: colors.inputBackground,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: TextField(
          controller: controller.messageController,
          enabled: hasMessages,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 14.sp,
          ),
          decoration: InputDecoration(
            hintText: hasMessages ? 'Type a message...' : 'No messages remaining',
            hintStyle: TextStyle(
              color: colors.textSecondary,
              fontSize: 14.sp,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16.w,
              vertical: 10.h,
            ),
          ),
          onSubmitted: (_) => controller.sendMessage(),
        ),
      );
    });
  }

  Widget _buildSendButton() {
    return GestureDetector(
      onTap: () => controller.sendMessage(),
      child: Container(
        width: 44.w,
        height: 44.w,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.send,
          color: Colors.white,
          size: 20.r,
        ),
      ),
    );
  }

  Future<void> _pickImage(BuildContext context) async {
    final colors = AppColorScheme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.photo_library, color: colors.textPrimary),
                title: Text(
                  'Gallery',
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
                ),
                onTap: () {
                  Get.back();
                  _pickFromSource(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt, color: colors.textPrimary),
                title: Text(
                  'Camera',
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
                ),
                onTap: () {
                  Get.back();
                  _pickFromSource(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: source, imageQuality: 80);
      if (image != null) {
        final file = File(image.path);
        controller.isSending.value = true;
        try {
          final imageUrl = await controller.uploadImage(file);
          if (imageUrl != null) {
            await controller.sendMessage(imageUrl: imageUrl);
          }
        } finally {
          controller.isSending.value = false;
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }
}
