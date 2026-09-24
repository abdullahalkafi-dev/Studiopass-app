import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/services/notification_service.dart';
import 'package:studiopass/core/models/user_model.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/utils/profile_gate.dart';

class ProfileController extends GetxController {
  var userProfile = Rxn<UserModel>();
  var isLoading = false.obs;
  var isSaving = false.obs;
  var selectedImageFile = Rxn<File>();
  bool _gateChecked = false;

  /// Resolves avatar URLs — handles MinIO paths, relative paths, and full URLs
  static String resolveAvatarUrl(String? avatar) {
    if (avatar == null || avatar.isEmpty) return '';
    return ApiEndpoints.minioImageUrl(avatar);
  }

  @override
  void onInit() {
    super.onInit();
    _loadLocalProfile();
    fetchProfile();
  }

  void _loadLocalProfile() {
    final local = SharedPrefs.getUserProfile();
    if (local != null) {
      userProfile.value = local;
      _enforceProfileGate(local);
    }
  }

  /// Hard gate: incomplete profile (missing name and/or image) → completion screen.
  void _enforceProfileGate([UserModel? user]) {
    final profile = user ?? userProfile.value;
    if (ProfileGate.isComplete(profile) || _gateChecked) return;
    if (Get.currentRoute == AppRoutes.profileCompletion) {
      _gateChecked = true;
      return;
    }
    _gateChecked = true;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!ProfileGate.isComplete(userProfile.value)) {
        Get.offAllNamed(AppRoutes.profileCompletion);
      }
    });
  }

  Future<void> fetchProfile() async {
    isLoading.value = true;
    try {
      final response = await ApiService.get(ApiEndpoints.userProfile);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final user = UserModel.fromJson(result['data']);
        userProfile.value = user;
        update();
        // Update local storage
        await SharedPrefs.updateUserData(result['data']);
        _enforceProfileGate(user);
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> updateProfile({String? fullName, String? countryId, File? avatarFile}) async {
    isSaving.value = true;
    try {
      dynamic result;

      if (avatarFile != null) {
        // Single atomic multipart PATCH request with both image and profile text fields
        final fields = <String, String>{};
        if (fullName != null && fullName.isNotEmpty) fields['fullName'] = fullName;
        if (countryId != null && countryId.isNotEmpty) fields['countryId'] = countryId;

        final response = await ApiService.uploadFile(
          ApiEndpoints.userProfile,
          avatarFile,
          method: 'PATCH',
          fieldName: 'image',
          fields: fields,
        );
        result = ApiService.handleResponse(response);
      } else {
        // JSON PATCH request if only text fields changed
        final body = <String, dynamic>{};
        if (fullName != null && fullName.isNotEmpty) body['fullName'] = fullName;
        if (countryId != null && countryId.isNotEmpty) body['countryId'] = countryId;

        if (body.isEmpty) {
          // Nothing to update
          return true;
        }

        final response = await ApiService.patch(ApiEndpoints.userProfile, body);
        result = ApiService.handleResponse(response);
      }

      if (result['success'] == true) {
        selectedImageFile.value = null;
        if (result['data'] != null) {
          final user = UserModel.fromJson(result['data']);
          userProfile.value = user;
          await SharedPrefs.updateUserData(result['data']);
        }
        await fetchProfile();
        Get.snackbar('Success', 'Profile updated successfully');
        return true;
      } else {
        final errorMsg = result['message']?.toString() ?? 'Failed to update profile';
        Get.snackbar('Error', errorMsg);
        return false;
      }
    } catch (e) {
      debugPrint("Error updating profile: $e");
      final cleanMessage = e.toString().replaceFirst('Exception: ', '').trim();
      Get.snackbar('Error', cleanMessage.isNotEmpty ? cleanMessage : 'Failed to update profile');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> updatePreferences({String? theme, String? language}) async {
    isSaving.value = true;
    try {
      // Always save locally first so theme persists even if API fails
      if (theme != null) {
        final currentPrefs = userProfile.value?.preferences;
        final updatedLocalPrefs = {
          'theme': theme,
          'language': currentPrefs?.language ?? 'english',
        };
        await SharedPrefs.updateUserData({'preferences': updatedLocalPrefs});
        if (userProfile.value != null) {
          userProfile.value = userProfile.value!.copyWith(
            preferences: UserPreferences.fromJson(updatedLocalPrefs),
          );
        }
      }
      if (language != null) {
        final currentPrefs = userProfile.value?.preferences;
        final updatedLocalPrefs = {
          'theme': currentPrefs?.theme ?? 'dark',
          'language': language,
        };
        await SharedPrefs.updateUserData({'preferences': updatedLocalPrefs});
        if (userProfile.value != null) {
          userProfile.value = userProfile.value!.copyWith(
            preferences: UserPreferences.fromJson(updatedLocalPrefs),
          );
        }
      }

      // Then sync to API in background
      final body = <String, dynamic>{};
      if (theme != null) body['theme'] = theme;
      if (language != null) body['language'] = language;

      final response = await ApiService.patch(ApiEndpoints.userPreferences, body);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final updatedPrefs = result['data']['preferences'];
        if (userProfile.value != null) {
          userProfile.value = userProfile.value!.copyWith(
            preferences: UserPreferences.fromJson(updatedPrefs),
          );
          await SharedPrefs.updateUserData({'preferences': updatedPrefs});
        }
      }
    } catch (e) {
      debugPrint("Error updating preferences: $e");
    } finally {
      isSaving.value = false;
    }
  }

  void logout() async {
    await NotificationService.clearTokenOnLogout();
    SocketService.disconnect();
    SharedPrefs.clear();
    userProfile.value = null;
    selectedImageFile.value = null;
    _gateChecked = false;
    Get.offAllNamed(AppRoutes.login);
  }
}
