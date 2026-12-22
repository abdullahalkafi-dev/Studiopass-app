import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/session_manager.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../widgets/va_rows.dart';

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
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1024, maxHeight: 1024);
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
          aspectRatioPresets: [CropAspectRatioPreset.square],
          cropStyle: CropStyle.circle,
        ),
        IOSUiSettings(
          title: 'Crop Profile Picture',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPresets: [CropAspectRatioPreset.square],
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

    // VA1: client Edit profile: inner header, ringed avatar, glass field card, main gradient button
    return VaScaffold(
      appBar: vaInnerAppBar(context, title: 'Edit profile'),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 19.w),
          child: Column(
            children: [
              SizedBox(height: 16.h),
              // Avatar with camera icon & recommendation
              _buildAvatarSection(context),
              SizedBox(height: 8.h),
              Text(
                'Recommended: 500 × 500 px (1:1)',
                style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
              ),
              SizedBox(height: 24.h),
              // Form fields
              _buildInfoCard(context, [
                // Name (editable)
                _buildEditableField(context, label: 'Name', controller: nameController, editable: true),
                _buildDivider(context),
                // Phone (read-only)
                _buildReadonlyField(context, label: 'Phone Number', value: phone),
                _buildDivider(context),
                // Country (read-only, no edit icon)
                _buildReadonlyField(context, label: 'Country', value: country),
              ]),
              SizedBox(height: 40.h),
              // Save Button (disabled until changes)
              Obx(() {
                final saving = controller.isSaving.value;
                return Opacity(
                  opacity: _hasChanges || saving ? 1 : 0.45,
                  child: GestureDetector(
                    onTap: _hasChanges && !saving
                        ? () async {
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
                          }
                        : null,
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
                          saving
                              ? SizedBox(
                                  width: 22.r,
                                  height: 22.r,
                                  child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(
                                  'Save changes',
                                  style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.w500),
                                ),
                          Positioned(
                            bottom: 6.h,
                            child: Container(
                              width: 36.w,
                              height: 3.h,
                              decoration: BoxDecoration(gradient: AppColors.fireGradient, borderRadius: BorderRadius.circular(3.r)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              SizedBox(height: 24.h),
              // Delete account (Google Play requires an in-app way to delete the account)
              TextButton.icon(
                onPressed: _deleting ? null : () => _confirmDeleteAccount(context),
                icon: Icon(LucideIcons.trash2, color: AppColors.error, size: 19.r),
                label: Text(
                  'Delete account',
                  style: TextStyle(color: AppColors.error, fontSize: 15.sp, fontWeight: FontWeight.w500),
                ),
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }

  bool _deleting = false;

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final colors = AppColorScheme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text('Delete your account?', style: TextStyle(color: colors.textPrimary)),
        content: Text(
          'This deletes your account now. Your name, photo and phone number are erased, '
          'and your remaining Studio Credits are lost. Payment records are kept without your '
          'personal details. This cannot be undone.',
          style: TextStyle(color: colors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: TextStyle(color: colors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Delete account',
              style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _deleting = true);
    try {
      final response = await ApiService.delete(ApiEndpoints.userProfile);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        // The server already ended every session, so log out locally without calling it again.
        await SessionManager.logout(notifyServer: false);
        Get.snackbar('Account deleted', 'Your account has been deleted.');
        return;
      }
      String message = 'Could not delete your account. Please try again.';
      try {
        final body = jsonDecode(response.body);
        if (body is Map && body['message'] is String) message = body['message'] as String;
      } catch (_) {}
      Get.snackbar('Delete account', message);
    } catch (_) {
      Get.snackbar('Delete account', 'No connection. Please try again.');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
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
              width: 128.r,
              height: 128.r,
              padding: EdgeInsets.all(3.r),
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: _avatarRing),
              child: Container(
                padding: EdgeInsets.all(3.r),
                decoration: BoxDecoration(shape: BoxShape.circle, color: colors.background),
                child: Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: colors.chip),
                  clipBehavior: Clip.antiAlias,
                  child: localFile != null
                      ? Image.file(localFile, fit: BoxFit.cover)
                      : avatarUrl.isNotEmpty
                      ? AppNetworkImage(url: avatarUrl, fit: BoxFit.cover, fallback: _buildDefaultAvatar(context))
                      : _buildDefaultAvatar(context),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => _pickAndCropImage(context),
              child: Container(
                width: 38.r,
                height: 38.r,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.background, width: 3),
                ),
                child: Icon(LucideIcons.camera, color: colors.textOnPrimary, size: 18.r),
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
      color: colors.chip,
      child: Icon(LucideIcons.user, color: colors.accentText, size: 44.r),
    );
  }

  Widget _buildInfoCard(BuildContext context, List<Widget> children) {

    return Container(
      width: double.infinity,
      decoration: vaGlass(context, radius: 20.r),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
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
            style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w500),
                  decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                ),
              ),
              if (editable)
                Padding(
                  padding: EdgeInsets.only(left: 8.w),
                  child: Icon(LucideIcons.pencil, color: AppColorScheme.of(context).accentText, size: 17.r),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadonlyField(BuildContext context, {required String label, required String value}) {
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
              style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
            ),
            SizedBox(height: 4.h),
            Text(
              value,
              style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Divider(height: 1, color: colors.border, indent: 16.w, endIndent: 16.w);
  }

  /// VA1 client avatar ring (orange -> pink -> blue)
  static const _avatarRing = SweepGradient(
    colors: [Color(0xFF00A3FF), Color(0xFFFF6B3D), Color(0xFFFF2E7A), Color(0xFF7B5CFF), Color(0xFF00A3FF)],
  );
}
