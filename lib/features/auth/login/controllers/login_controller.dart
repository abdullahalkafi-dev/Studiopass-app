import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:country_picker/country_picker.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/location_service.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/utils/phone_validator.dart';

class LoginController extends GetxController {
  final phoneController = TextEditingController();

  var selectedCountry = Rxn<Country>(Country.parse('UG'));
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
    final colors = AppColorScheme.of(context);

    showCountryPicker(
      context: context,
      showPhoneCode: true,
      // Uganda first (MVP market); the rest stay available, alphabetically
      favorite: const ['UG'],
      countryListTheme: CountryListThemeData(
        backgroundColor: colors.cardBackground,
        textStyle: TextStyle(color: colors.textPrimary, fontSize: 16),
        searchTextStyle: TextStyle(color: colors.textPrimary, fontSize: 16),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        inputDecoration: InputDecoration(
          hintText: 'Search country',
          hintStyle: TextStyle(color: colors.textSecondary),
          prefixIcon: Icon(Icons.search, color: colors.textSecondary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: colors.inputBackground,
        ),
      ),
      onSelect: (Country country) {
        selectedCountry.value = country;
      },
    );
  }

  var isLoading = false.obs;

  void onNext() async {
    final rawPhone = phoneController.text.trim();
    if (rawPhone.isEmpty) {
      _showError("Please enter your mobile number");
      return;
    }

    final country = selectedCountry.value;
    if (country == null) {
      _showError("Please select a country");
      return;
    }

    // Local pre-network country validation
    final validation = PhoneValidator.validatePhoneNumber(
      rawPhone,
      iso: country.countryCode,
      dialCode: "+${country.phoneCode}",
      countryName: country.name,
    );

    if (!validation.isValid || validation.cleanNational == null) {
      _showError(validation.error ?? "Invalid phone number for ${country.name}");
      return;
    }

    isLoading.value = true;
    try {
      final body = {
        "phone": validation.cleanNational!,
        "countryCode": "+${country.phoneCode}",
        "countryName": country.name,
      };

      final response = await ApiService.post(ApiEndpoints.register, body);
      final data = ApiService.handleResponse(response);

      if (data['success'] == true) {
        Get.toNamed(
          AppRoutes.otp,
          arguments: {
            "phone": validation.cleanNational!,
            "countryCode": "+${country.phoneCode}",
            "countryName": country.name,
            "fullPhone": validation.fullPhone ?? "+${country.phoneCode}${validation.cleanNational!}",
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
      backgroundColor: Colors.redAccent,
      colorText: Colors.white,
    );
  }
}
