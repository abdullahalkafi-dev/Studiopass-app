import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/services/notification_service.dart';
import 'package:studiopass/core/models/user_model.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/controllers/theme_controller.dart';
import 'package:studiopass/features/profile/screens/profile_completion_modal.dart';

class ProfileController extends GetxController {
  var userProfile = Rxn<UserModel>();
  var isLoading = false.obs;
  var isSaving = false.obs;
  var selectedImageFile = Rxn<File>();
  bool _modalShown = false;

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
      // Check if profile is incomplete and show modal
      if (!local.profileCompleted && !_modalShown) {
        _modalShown = true;
        Future.delayed(const Duration(milliseconds: 500), () {
          ProfileCompletionModal.show();
        });
      }
    }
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
        // Show completion modal if needed
        if (!user.profileCompleted && !_modalShown) {
          _modalShown = true;
          Future.delayed(const Duration(milliseconds: 500), () {
            ProfileCompletionModal.show();
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfile({String? fullName, String? countryId, File? avatarFile}) async {
    isSaving.value = true;
    try {
      // Upload avatar first if provided
      String? avatarPath;
      if (avatarFile != null) {
        avatarPath = await _uploadAvatar(avatarFile);
      }

      // Build update body
      final body = <String, dynamic>{};
      if (fullName != null) body['fullName'] = fullName;
      if (countryId != null) body['countryId'] = countryId;

      if (body.isNotEmpty) {
        final response = await ApiService.patch(ApiEndpoints.userProfile, body);
        final result = ApiService.handleResponse(response);
        if (result['success'] == true) {
          // Re-fetch profile to get full updated data including avatar URL
          selectedImageFile.value = null;
          await fetchProfile();
          Get.back();
          Get.snackbar('Success', 'Profile updated successfully');
          return;
        }
      } else if (avatarPath != null) {
        // Avatar was uploaded separately, just re-fetch
        selectedImageFile.value = null;
        await fetchProfile();
        Get.back();
        Get.snackbar('Success', 'Profile updated successfully');
        return;
      }
    } catch (e) {
      debugPrint("Error updating profile: $e");
      Get.snackbar('Error', 'Failed to update profile');
    } finally {
      isSaving.value = false;
    }
  }

  Future<String?> _uploadAvatar(File imageFile) async {
    try {
      final token = SharedPrefs.getToken();
      final request = http.MultipartRequest(
        'PATCH',
        Uri.parse('${ApiService.baseUrl}${ApiEndpoints.userProfile}'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        return result['data']['avatar'];
      }
    } catch (e) {
      debugPrint("Error uploading avatar: $e");
    }
    return null;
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
    Get.offAllNamed(AppRoutes.login);
  }
}
