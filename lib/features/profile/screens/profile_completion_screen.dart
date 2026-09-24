import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/utils/profile_gate.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

/// Hard gate: user cannot reach Home until name AND profile photo are set.
class ProfileCompletionScreen extends StatefulWidget {
  const ProfileCompletionScreen({super.key});

  @override
  State<ProfileCompletionScreen> createState() =>
      _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final controller = Get.find<ProfileController>();
    _nameController = TextEditingController(
      text: controller.userProfile.value?.fullName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAndCropImage() async {
    final controller = Get.find<ProfileController>();
    final picked = await ImagePicker().pickImage(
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
          aspectRatioPresets: const [CropAspectRatioPreset.square],
          cropStyle: CropStyle.circle,
        ),
        IOSUiSettings(
          title: 'Crop Profile Picture',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPresets: const [CropAspectRatioPreset.square],
          cropStyle: CropStyle.circle,
        ),
      ],
    );

    if (cropped != null && mounted) {
      controller.selectedImageFile.value = File(cropped.path);
    }
  }

  Future<void> _save() async {
    final controller = Get.find<ProfileController>();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      Get.snackbar(
        'Required',
        'Please enter your name',
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    final hasLocalImage = controller.selectedImageFile.value != null;
    final hasRemoteImage =
        (controller.userProfile.value?.avatar ?? '').trim().isNotEmpty;
    if (!hasLocalImage && !hasRemoteImage) {
      Get.snackbar(
        'Required',
        'Profile photo is required',
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    final success = await controller.updateProfile(
      fullName: name,
      avatarFile: controller.selectedImageFile.value,
    );
    if (!success) return;

    await controller.fetchProfile();
    if (!ProfileGate.isComplete(controller.userProfile.value)) {
      Get.snackbar(
        'Required',
        'Name and profile photo are both required to continue',
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    DeepLinkRouter.consumePending();
    Get.offAllNamed(AppRoutes.main);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();
    final colors = AppColorScheme.of(context);

    // Belt-and-suspenders: if already complete, leave immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ProfileGate.isComplete(controller.userProfile.value)) {
        Get.offAllNamed(AppRoutes.main);
      }
    });

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Complete Your Profile',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Name and profile photo are required before you can continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 32.h),
                Center(
                  child: GestureDetector(
                    onTap: _pickAndCropImage,
                    child: Obx(() {
                      final localFile = controller.selectedImageFile.value;
                      final avatarUrl = ProfileController.resolveAvatarUrl(
                        controller.userProfile.value?.avatar,
                      );
                      return Stack(
                        children: [
                          Container(
                            width: 110.w,
                            height: 110.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary.withValues(alpha: 0.2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: localFile != null
                                ? Image.file(localFile, fit: BoxFit.cover)
                                : avatarUrl.isNotEmpty
                                    ? Image.network(
                                        avatarUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Icon(
                                          Icons.person,
                                          color: colors.textOnPrimary,
                                          size: 52.w,
                                        ),
                                      )
                                    : Icon(
                                        Icons.person,
                                        color: colors.textOnPrimary,
                                        size: 52.w,
                                      ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 34.w,
                              height: 34.w,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.cardBackground,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.camera_alt,
                                color: colors.textOnPrimary,
                                size: 16.w,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Photo required · 500 × 500 px recommended',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textSecondary, fontSize: 12.sp),
                ),
                SizedBox(height: 28.h),
                TextField(
                  controller: _nameController,
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
                  decoration: InputDecoration(
                    labelText: 'Full name *',
                    hintText: 'Enter your name',
                    labelStyle: TextStyle(color: colors.textSecondary),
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
                const Spacer(),
                Obx(
                  () => SizedBox(
                    height: 56.h,
                    child: ElevatedButton(
                      onPressed: controller.isSaving.value ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor:
                            AppColors.primary.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                      child: controller.isSaving.value
                          ? SizedBox(
                              width: 24.w,
                              height: 24.w,
                              child: CircularProgressIndicator(
                                color: colors.textOnPrimary,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Save & Continue',
                              style: TextStyle(
                                color: colors.textOnPrimary,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'You cannot skip this step.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textSecondary, fontSize: 12.sp),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
