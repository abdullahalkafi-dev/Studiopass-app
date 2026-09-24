import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/notification_service.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/utils/profile_gate.dart';

class OtpController extends GetxController {
  final otpController = TextEditingController();
  final focusNode = FocusNode();
  var timerCount = 30.obs;
  var canResend = false.obs;

  late String phone;
  late String countryCode;
  late String countryName;

  @override
  void onInit() {
    super.onInit();
    phone = Get.arguments['phone'] ?? '';
    countryCode = Get.arguments['countryCode'] ?? '';
    countryName = Get.arguments['countryName'] ?? '';
    startTimer();
  }

  @override
  void onReady() {
    super.onReady();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!focusNode.hasFocus) {
        focusNode.requestFocus();
      }
    });
  }

  @override
  void onClose() {
    otpController.dispose();
    focusNode.dispose();
    super.onClose();
  }

  void startTimer() {
    timerCount.value = 30;
    canResend.value = false;
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (timerCount.value > 0) {
        timerCount.value--;
        return true;
      }
      canResend.value = true;
      return false;
    });
  }

  Future<void> verifyOtp() async {
    final otp = otpController.text.trim();
    if (otp.length == 4) {
      Get.dialog(
        const CustomProgressDialog(isSuccess: false),
        barrierDismissible: false,
      );

      try {
        final body = {
          "phone": phone,
          "countryCode": countryCode,
          "otp": otp,
          "countryName": countryName,
        };

        final response = await ApiService.post(ApiEndpoints.verifyOtp, body);
        final data = ApiService.handleResponse(response);

        if (data['success'] == true) {
          // Save Session
          final authData = data['data'];
          await SharedPrefs.saveSession(
            accessToken: authData['accessToken'],
            refreshToken: authData['refreshToken'],
            userData: authData['user'],
          );

          // Send FCM token to backend after login
          NotificationService.sendTokenAfterLogin();

          Get.back(); // Hide loading
          Get.dialog(
            const CustomProgressDialog(isSuccess: true),
            barrierDismissible: false,
          );

          await Future.delayed(const Duration(milliseconds: 1500));
          Get.back(); // Hide success
          // Hard gate: name + image required before Main/Home
          final route = ProfileGate.postAuthRoute();
          Get.offAllNamed(route);
          if (route == AppRoutes.main) {
            // Open any deep link queued before login only after gate passes
            Future.delayed(const Duration(milliseconds: 400), () {
              DeepLinkRouter.consumePending();
            });
          }
        } else {
          Get.back();
          _showError(data['message'] ?? "Verification failed");
        }
      } catch (e) {
        Get.back();
        _showError("Invalid OTP or something went wrong.");
        debugPrint("Verification Error: $e");
      }
    } else {
      _showError("Please enter a valid 4-digit code");
    }
  }

  void resendOtp() async {
    if (canResend.value) {
      try {
        final body = {
          "phone": phone,
          "countryCode": countryCode,
        };
        final response = await ApiService.post(ApiEndpoints.resendOtp, body);
        final data = ApiService.handleResponse(response);

        if (data['success'] == true) {
          startTimer();
          Get.snackbar(
            "Success",
            "OTP resent successfully",
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        } else {
          _showError(data['message'] ?? "Failed to resend OTP");
        }
      } catch (e) {
        _showError("Failed to resend OTP. Please try again.");
      }
    }
  }

  void _showError(String message) {
    Get.snackbar(
      "Error",
      message,
      backgroundColor: Colors.redAccent,
      colorText: Colors.white,
    );
  }
}
