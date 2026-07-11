import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class LocationService extends GetxService {
  static LocationService get to => Get.find();

  Future<String?> getCountryCode() async {
    String? countryCode;

    try {
      debugPrint("LocationService: Checking if service is enabled...");
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint("LocationService: Location services are disabled. Falling back to IP...");
        return await _getCountryByIP();
      }

      debugPrint("LocationService: Checking permissions...");
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        debugPrint("LocationService: Permission denied, requesting...");
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint("LocationService: Permission denied again. Falling back to IP...");
          return await _getCountryByIP();
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint("LocationService: Permission permanently denied. Falling back to IP...");
        return await _getCountryByIP();
      }

      debugPrint("LocationService: Getting current position (trying last known first)...");
      Position? position = await Geolocator.getLastKnownPosition();
      
      if (position == null) {
        debugPrint("LocationService: No last known position, fetching current...");
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.lowest,
          timeLimit: const Duration(seconds: 5),
        );
      }
      
      debugPrint("LocationService: Coordinates found: ${position.latitude}, ${position.longitude}");
      debugPrint("LocationService: Reverse geocoding coordinates...");
      
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(const Duration(seconds: 5));

        if (placemarks.isNotEmpty) {
          countryCode = placemarks.first.isoCountryCode;
          debugPrint("LocationService: Found ISO Code via GPS: $countryCode");
          return countryCode;
        }
      } catch (e) {
        debugPrint("LocationService: Reverse geocoding failed ($e). Falling back to IP...");
      }

    } catch (e) {
      debugPrint("LocationService GPS Error: $e. Falling back to IP...");
    }

    // Fallback to IP Geolocation if GPS fails
    return await _getCountryByIP();
  }

  Future<String?> _getCountryByIP() async {
    try {
      debugPrint("LocationService: Fetching country by IP via ipinfo.io...");
      final response = await http.get(
        Uri.parse('https://ipinfo.io/json'),
        headers: {'Authorization': 'Bearer af9e8722d71bf5'},
      ).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final code = data['country'];
        debugPrint("LocationService: Found ISO Code via IP: $code");
        return code;
      } else {
        debugPrint("LocationService: ipinfo.io returned status ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("LocationService IP Error: $e");
    }
    return null;
  }
}
