import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

class AccountInformationScreen extends GetView<ProfileController> {
  const AccountInformationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final nameController = TextEditingController(
      text: controller.userProfile.value?.fullName ?? '',
    );
    final phoneController = TextEditingController(
      text: controller.userProfile.value?.phone ?? '',
    );
    final countryController = TextEditingController(
      text: controller.userProfile.value?.countryName ?? '',
    );

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Account Information',
          style: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            children: [
              SizedBox(height: 32.h),
              // Avatar with camera icon
              _buildAvatarSection(context),
              SizedBox(height: 32.h),
              // Form fields
              _buildInfoCard(context, [
                _buildEditableField(
                  context,
                  label: 'Name',
                  value: nameController.text,
                  editable: true,
                ),
                _buildDivider(context),
                _buildEditableField(
                  context,
                  label: 'Phone Number',
                  value: phoneController.text,
                  editable: false,
                ),
                _buildDivider(context),
                _buildEditableField(
                  context,
                  label: 'Change Country',
                  value: countryController.text,
                  editable: true,
                ),
              ]),
              SizedBox(height: 40.h),
              // Next Button
              SizedBox(
                width: double.infinity,
                height: 56.h,
                child: ElevatedButton(
                  onPressed: () async {
                    await controller.updateProfile(
                      fullName: nameController.text.isNotEmpty ? nameController.text : null,
                      avatarFile: controller.selectedImageFile.value,
                    );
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
                          'Next',
                          style: TextStyle(
                            color: colors.textOnPrimary,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        )),
                ),
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Obx(() {
      final user = controller.userProfile.value;
      final localFile = controller.selectedImageFile.value;
      final avatarUrl = ProfileController.resolveAvatarUrl(user?.avatar);

      return Stack(
        children: [
          GestureDetector(
            onTap: () async {
              final picker = ImagePicker();
              final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
              if (picked != null) {
                controller.selectedImageFile.value = File(picked.path);
              }
            },
            child: Container(
              width: 120.w,
              height: 120.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.2),
              ),
              clipBehavior: Clip.antiAlias,
              child: localFile != null
                  ? Image.file(localFile, fit: BoxFit.cover)
                  : avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildDefaultAvatar(context),
                        )
                      : _buildDefaultAvatar(context),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: colors.background, width: 3),
              ),
              child: Icon(Icons.camera_alt, color: colors.textOnPrimary, size: 18.w),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      color: AppColors.primary.withOpacity(0.3),
      child: Icon(Icons.person, color: colors.textOnPrimary, size: 48.w),
    );
  }

  Widget _buildInfoCard(BuildContext context, List<Widget> children) {
    final colors = AppColorScheme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildEditableField(
    BuildContext context, {
    required String label,
    required String value,
    required bool editable,
  }) {
    final colors = AppColorScheme.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  value,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (editable)
            Icon(Icons.edit_outlined, color: AppColors.grey500, size: 20.w),
        ],
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Divider(
      height: 1,
      color: colors.divider,
      indent: 16.w,
      endIndent: 16.w,
    );
  }
}
