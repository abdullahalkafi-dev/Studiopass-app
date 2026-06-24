import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

class ProfileCompletionModal extends GetView<ProfileController> {
  const ProfileCompletionModal({super.key});

  static void show() {
    Get.bottomSheet(
      const ProfileCompletionModal(),
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nameController = TextEditingController(
      text: controller.userProfile.value?.fullName ?? '',
    );

    return PopScope(
      canPop: false,
      child: Container(
        height: Get.height * 0.7,
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: EdgeInsets.only(top: 12.h),
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.grey500,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 24.h),
            // Title
            Text(
              'Complete Your Profile',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              child: Text(
                'Add your name and photo to personalize your experience',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.grey500,
                  fontSize: 14.sp,
                ),
              ),
            ),
            SizedBox(height: 32.h),
            // Avatar picker
            GestureDetector(
              onTap: () async {
                final picker = ImagePicker();
                final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                if (picked != null) {
                  controller.selectedImageFile.value = File(picked.path);
                }
              },
              child: Obx(() {
                final localFile = controller.selectedImageFile.value;
                final avatarUrl = ProfileController.resolveAvatarUrl(controller.userProfile.value?.avatar);
                return Stack(
                  children: [
                    Container(
                      width: 100.w,
                      height: 100.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withOpacity(0.2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: localFile != null
                          ? Image.file(localFile, fit: BoxFit.cover)
                          : avatarUrl.isNotEmpty
                              ? Image.network(avatarUrl, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(Icons.person, color: Colors.white, size: 48.w))
                              : Icon(Icons.person, color: Colors.white, size: 48.w),
                    ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.cardBackground, width: 2),
                      ),
                      child: Icon(Icons.camera_alt, color: Colors.white, size: 16.w),
                    ),
                  ),
                ],
              );
              }),
            ),
            SizedBox(height: 24.h),
            // Name field
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              child: TextField(
                controller: nameController,
                style: TextStyle(color: Colors.white, fontSize: 16.sp),
                decoration: InputDecoration(
                  hintText: 'Enter your name',
                  hintStyle: TextStyle(color: AppColors.grey500),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ),
            const Spacer(),
            // Save Button
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
              child: SizedBox(
                width: double.infinity,
                height: 56.h,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) {
                      Get.snackbar('Error', 'Please enter your name',
                          snackPosition: SnackPosition.BOTTOM);
                      return;
                    }
                    await controller.updateProfile(
                      fullName: nameController.text.trim(),
                      avatarFile: controller.selectedImageFile.value,
                    );
                    if (controller.userProfile.value?.profileCompleted == true) {
                      Get.back();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                  child: Obx(() => controller.isSaving.value
                      ? SizedBox(
                          width: 24.w,
                          height: 24.w,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Save & Continue',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
