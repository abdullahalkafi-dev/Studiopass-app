import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

class AccountInformationScreen extends StatefulWidget {
  const AccountInformationScreen({super.key});

  @override
  State<AccountInformationScreen> createState() => _AccountInformationScreenState();
}

class _AccountInformationScreenState extends State<AccountInformationScreen> {
  final ProfileController controller = Get.find<ProfileController>();
  late TextEditingController nameController;
  bool _hasChanges = false;
  String _initialName = '';

  @override
  void initState() {
    super.initState();
    _initialName = controller.userProfile.value?.fullName ?? '';
    nameController = TextEditingController(text: _initialName);
    nameController.addListener(_checkChanges);
    controller.userProfile.listen((_) => _checkChanges());
  }

  @override
  void dispose() {
    nameController.removeListener(_checkChanges);
    nameController.dispose();
    super.dispose();
  }

  void _checkChanges() {
    final nameChanged = nameController.text != _initialName;
    final imageChanged = controller.selectedImageFile.value != null;
    final hasNewChanges = nameChanged || imageChanged;
    if (hasNewChanges != _hasChanges) {
      setState(() => _hasChanges = hasNewChanges);
    }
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
      _checkChanges();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final phone = controller.userProfile.value?.phone ?? '';
    final country = controller.userProfile.value?.countryName ?? '';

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
              // Avatar with camera icon & recommendation
              _buildAvatarSection(context),
              SizedBox(height: 8.h),
              Text(
                'Recommended: 500 × 500 px (1:1)',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 24.h),
              // Form fields
              _buildInfoCard(context, [
                // Name (editable)
                _buildEditableField(
                  context,
                  label: 'Name',
                  controller: nameController,
                  editable: true,
                ),
                _buildDivider(context),
                // Phone (read-only)
                _buildReadonlyField(
                  context,
                  label: 'Phone Number',
                  value: phone,
                ),
                _buildDivider(context),
                // Country (read-only, no edit icon)
                _buildReadonlyField(
                  context,
                  label: 'Country',
                  value: country,
                ),
              ]),
              SizedBox(height: 40.h),
              // Save Button (disabled until changes)
              SizedBox(
                width: double.infinity,
                height: 56.h,
                child: ElevatedButton(
                  onPressed: _hasChanges ? () async {
                    final success = await controller.updateProfile(
                      fullName: nameController.text.isNotEmpty ? nameController.text : null,
                      avatarFile: controller.selectedImageFile.value,
                    );
                    if (success) {
                      if (mounted) {
                        setState(() {
                          _initialName = nameController.text;
                          _hasChanges = false;
                        });
                      }
                      Get.back();
                    }
                  } : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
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
                          'Save',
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
            onTap: () => _pickAndCropImage(context),
            child: Container(
              width: 120.w,
              height: 120.w,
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
                          errorBuilder: (context, error, stackTrace) => _buildDefaultAvatar(context),
                        )
                      : _buildDefaultAvatar(context),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => _pickAndCropImage(context),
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
          ),
        ],
      );
    });
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      color: AppColors.primary.withValues(alpha: 0.3),
      child: Icon(Icons.person, color: colors.textOnPrimary, size: 48.w),
    );
  }

  Widget _buildInfoCard(BuildContext context, List<Widget> children) {
    final colors = AppColorScheme.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildEditableField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required bool editable,
  }) {
    final colors = AppColorScheme.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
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
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (editable)
                Padding(
                  padding: EdgeInsets.only(left: 8.w),
                  child: Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                    size: 18.sp,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadonlyField(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final colors = AppColorScheme.of(context);

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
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
