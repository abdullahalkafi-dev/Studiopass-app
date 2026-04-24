import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:studiopass/core/routes/app_routes.dart';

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
      timerCount.value--;
      if (timerCount.value == 0) {
        canResend.value = true;
        return false;
      }
      return true;
    });
  }

  void verifyOtp() {
    if (otpController.text.length == 4) {
      // Assuming 4 digit OTP for now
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
