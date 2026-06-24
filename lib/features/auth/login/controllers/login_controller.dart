import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:country_picker/country_picker.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/location_service.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';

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
        textStyle: const TextStyle(color: Colors.white, fontSize: 16),
        searchTextStyle: const TextStyle(color: Colors.white, fontSize: 16),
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

  var isLoading = false.obs;

  void onNext() async {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      _showError("Please enter your mobile number");
      return;
    }

    final country = selectedCountry.value;
    if (country == null) {
      _showError("Please select a country");
      return;
    }

    isLoading.value = true;
    try {
      final body = {
        "phone": phone,
        "countryCode": "+${country.phoneCode}",
        "countryName": country.name,
      };

      final response = await ApiService.post(ApiEndpoints.register, body);
      final data = ApiService.handleResponse(response);

      if (data['success'] == true) {
        Get.toNamed(
          AppRoutes.otp,
          arguments: {
            "phone": phone,
            "countryCode": "+${country.phoneCode}",
            "countryName": country.name,
          },
        );
      } else {
        _showError(data['message'] ?? "Registration failed");
      }
    } catch (e) {
      _showError("Something went wrong. Please try again.");
      debugPrint("Registration Error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void _showError(String message) {
    Get.snackbar(
      "Error",
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.redAccent,
      colorText: Colors.white,
    );
  }
}
