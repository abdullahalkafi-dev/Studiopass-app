import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';

class OtpController extends GetxController {
  final otpController = TextEditingController();
  var timerCount = 30.obs;
  var canResend = false.obs;

  @override
  void onInit() {
    super.onInit();
    startTimer();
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
    if (otpController.text.length == 4) {
      // Show Loading Dialog
      Get.dialog(
        const CustomProgressDialog(isSuccess: false),
        barrierDismissible: false,
      );

      // Simulate verification delay
      await Future.delayed(const Duration(seconds: 2));

      // Show Success State in same Dialog (via Get.replace or state management)
      // For simplicity in this flow, we'll hide and show success
      Get.back();
      Get.dialog(
        const CustomProgressDialog(isSuccess: true),
        barrierDismissible: false,
      );

      await Future.delayed(const Duration(milliseconds: 1500));
      
      Get.back(); // Hide dialog
      Get.offAllNamed(AppRoutes.home);
    } else {
      Get.snackbar(
        "Error",
        "Please enter a valid 4-digit code",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  void resendOtp() {
    if (canResend.value) {
      startTimer();
      // Logic to resend OTP
    }
  }
}
