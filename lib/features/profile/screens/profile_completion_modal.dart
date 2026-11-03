import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/utils/profile_gate.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';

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

  Future<void> _pickAndCropImage(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (picked == null) return;

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Profile Picture',
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: Colors.white,
          statusBarLight: false,
          activeControlsWidgetColor: AppColors.primary,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
          cropStyle: CropStyle.circle,
        ),
        IOSUiSettings(
          title: 'Crop Profile Picture',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
          cropStyle: CropStyle.circle,
        ),
      ],
    );

    if (cropped != null) {
      controller.selectedImageFile.value = File(cropped.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final nameController = TextEditingController(
      text: controller.userProfile.value?.fullName ?? '',
    );

    return Container(
      height: Get.height * 0.72,
      decoration: BoxDecoration(
        color: colors.cardBackground,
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
              color: colors.textPrimary,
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
                color: colors.textSecondary,
                fontSize: 14.sp,
              ),
            ),
          ),
          SizedBox(height: 24.h),
          // Avatar picker
          GestureDetector(
            onTap: () => _pickAndCropImage(context),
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
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: localFile != null
                        ? Image.file(localFile, fit: BoxFit.cover)
                        : avatarUrl.isNotEmpty
                            ? AppNetworkImage(url: avatarUrl, fit: BoxFit.cover, fallback: Icon(Icons.person, color: colors.textOnPrimary, size: 48.w))
                            : Icon(Icons.person, color: colors.textOnPrimary, size: 48.w),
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
                      border: Border.all(color: colors.cardBackground, width: 2),
                    ),
                    child: Icon(Icons.camera_alt, color: colors.textOnPrimary, size: 16.w),
                  ),
                ),
              ],
            );
            }),
          ),
          SizedBox(height: 8.h),
          Text(
            'Recommended: 500 × 500 px (1:1)',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.sp,
            ),
          ),
          SizedBox(height: 24.h),
          // Name field
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: TextField(
              controller: nameController,
              style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
              decoration: InputDecoration(
                hintText: 'Enter your name',
                hintStyle: TextStyle(color: colors.textSecondary),
                filled: true,
                fillColor: colors.inputBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: colors.border),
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
                    Get.snackbar('Error', 'Please enter your name');
                    return;
                  }
                  final hasImage = controller.selectedImageFile.value != null ||
                      (controller.userProfile.value?.avatar ?? '').trim().isNotEmpty;
                  if (!hasImage) {
                    Get.snackbar('Error', 'Profile photo is required');
                    return;
                  }
                  final success = await controller.updateProfile(
                    fullName: nameController.text.trim(),
                    avatarFile: controller.selectedImageFile.value,
                  );
                  if (success) {
                    await controller.fetchProfile();
                    if (!ProfileGate.isComplete(controller.userProfile.value)) {
                      Get.snackbar(
                        'Error',
                        'Name and profile photo are both required to continue',
                      );
                      return;
                    }
                    Get.offAllNamed(AppRoutes.main);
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
                        child: CircularProgressIndicator(color: colors.textOnPrimary, strokeWidth: 2),
                      )
                    : Text(
                        'Save & Continue',
                        style: TextStyle(
                          color: colors.textOnPrimary,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      )),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
