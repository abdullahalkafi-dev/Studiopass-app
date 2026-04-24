import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';

class LocationService extends GetxService {
  static LocationService get to => Get.find();

  Future<String?> getCountryCode() async {
    try {
      debugPrint("LocationService: Checking if service is enabled...");
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint("LocationService: Location services are disabled.");
        return null;
      }

      debugPrint("LocationService: Checking permissions...");
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        debugPrint("LocationService: Permission denied, requesting...");
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint("LocationService: Permission denied again.");
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint("LocationService: Permission permanently denied.");
        return null;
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
      
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        String? isoCode = placemarks.first.isoCountryCode;
        debugPrint("LocationService: Found ISO Code: $isoCode");
        return isoCode;
      }
    } catch (e) {
      debugPrint("LocationService Error: $e");
    }
    return null;
  }
}
