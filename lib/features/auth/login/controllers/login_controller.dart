import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:country_picker/country_picker.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/location_service.dart';

class LoginController extends GetxController {
  final phoneController = TextEditingController();

  var selectedCountry = Rxn<Country>(Country.parse('US'));
  var isLoadingLocation = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initLocation();
  }

  Future<void> _initLocation() async {
    isLoadingLocation.value = true;
    try {
      final code = await LocationService.to.getCountryCode();
      debugPrint("Detected Country Code: $code");
      if (code != null) {
        final country = CountryService().findByCode(code);
        if (country != null) {
          selectedCountry.value = country;
          debugPrint("Auto-set country to: ${country.name} (+${country.phoneCode})");
        }
      }
    } catch (e) {
      debugPrint("Error in _initLocation: $e");
    } finally {
      isLoadingLocation.value = false;
    }
  }

  void selectCountry(BuildContext context) {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      countryListTheme: CountryListThemeData(
        backgroundColor: const Color(0xFF1A1D2E),
        textStyle: const TextStyle(color: Colors.white),
        searchTextStyle: const TextStyle(color: Colors.white),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        inputDecoration: InputDecoration(
          hintText: 'Search country',
          hintStyle: const TextStyle(color: Colors.white38),
          prefixIcon: const Icon(Icons.search, color: Colors.white38),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white10,
        ),
      ),
      onSelect: (Country country) {
        selectedCountry.value = country;
      },
    );
  }

  void onNext() {
    if (phoneController.text.isNotEmpty) {
      Get.toNamed(AppRoutes.otp);
    } else {
      Get.snackbar(
        "Error",
        "Please enter your mobile number",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }
}
