import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:studiopass/core/models/user_model.dart';

class SharedPrefs {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Token Keys
  static const String _keyToken = 'auth_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyUserData = 'user_data';
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyFavouriteStations = 'favourite_stations';

  // Save Session
  static Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> userData,
  }) async {
    await _prefs.setString(_keyToken, accessToken);
    await _prefs.setString(_keyRefreshToken, refreshToken);
    await _prefs.setString(_keyUserData, jsonEncode(userData));
    await _prefs.setBool(_keyIsLoggedIn, true);
  }

  // Get Tokens
  static String? getToken() => _prefs.getString(_keyToken);
  static String? getRefreshToken() => _prefs.getString(_keyRefreshToken);

  // Get User Data
  static Map<String, dynamic>? getUserData() {
    final data = _prefs.getString(_keyUserData);
    if (data != null) return jsonDecode(data);
    return null;
  }

  // Get UserModel from stored data
  static UserModel? getUserProfile() {
    final data = getUserData();
    if (data == null) return null;
    return UserModel.fromJson(data);
  }

  // Check if profile is complete
  static bool isProfileComplete() {
    final data = getUserData();
    return data?['profileCompleted'] ?? false;
  }

  // Update user data field
  static Future<void> updateUserData(Map<String, dynamic> updates) async {
    final current = getUserData();
    if (current == null) return;
    current.addAll(updates);
    await _prefs.setString(_keyUserData, jsonEncode(current));
  }

  // Check if Logged In
  static bool isLoggedIn() => _prefs.getBool(_keyIsLoggedIn) ?? false;

  // Favourite Stations
  static List<String> getFavouriteStations() {
    return _prefs.getStringList(_keyFavouriteStations) ?? [];
  }

  static Future<void> setFavouriteStation(String stationId, bool isFavourite) async {
    final favourites = getFavouriteStations();
    if (isFavourite) {
      if (!favourites.contains(stationId)) {
        favourites.add(stationId);
      }
    } else {
      favourites.remove(stationId);
    }
    await _prefs.setStringList(_keyFavouriteStations, favourites);
  }

  static bool isFavouriteStation(String stationId) {
    return getFavouriteStations().contains(stationId);
  }

  // Clear Session (logout — remove auth data only)
  static Future<void> clearSession() async {
    await _prefs.remove(_keyToken);
    await _prefs.remove(_keyRefreshToken);
    await _prefs.remove(_keyUserData);
    await _prefs.setBool(_keyIsLoggedIn, false);
  }

  // Clear All (logout — remove everything)
  static Future<void> clear() async {
    await _prefs.clear();
  }
}
