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
  static const String _keyCachedStations = 'cached_stations_v1';
  static const String _keyPendingEndCall = 'pending_end_call_id';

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

  // Check if profile is complete — hard requirement: name AND avatar
  static bool isProfileComplete() {
    final profile = getUserProfile();
    if (profile == null) return false;
    return profile.fullName.trim().isNotEmpty &&
        (profile.avatar ?? '').trim().isNotEmpty;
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

  /// Offline-first station lists (radio/tv/channels raw API JSON).
  static Future<void> saveStationListCache(String category, List<dynamic> data) async {
    try {
      final map = _prefs.getString(_keyCachedStations);
      final decoded = map != null
          ? (jsonDecode(map) as Map<String, dynamic>)
          : <String, dynamic>{};
      decoded[category] = {'at': DateTime.now().toIso8601String(), 'data': data};
      await _prefs.setString(_keyCachedStations, jsonEncode(decoded));
    } catch (_) {}
  }

  static List<dynamic>? getStationListCache(String category, {Duration maxAge = const Duration(hours: 6)}) {
    try {
      final map = _prefs.getString(_keyCachedStations);
      if (map == null) return null;
      final decoded = jsonDecode(map) as Map<String, dynamic>;
      final entry = decoded[category];
      if (entry is! Map) return null;
      final at = DateTime.tryParse(entry['at']?.toString() ?? '');
      if (at == null || DateTime.now().difference(at) > maxAge) return null;
      final data = entry['data'];
      if (data is List) return data;
    } catch (_) {}
    return null;
  }

  /// A call the user ended on screen but the server may not have heard about yet (no signal at that moment)
  static String? getPendingEndCall() => _prefs.getString(_keyPendingEndCall);
  static Future<void> setPendingEndCall(String? callId) async {
    if (callId == null || callId.isEmpty) {
      await _prefs.remove(_keyPendingEndCall);
    } else {
      await _prefs.setString(_keyPendingEndCall, callId);
    }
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

  /// Logout / rejected session: removes everything that belongs to the signed-in user (tokens, profile,
  /// follow flags, cached station lists) so the next person on this phone never sees it, but keeps
  /// device-level settings.
  static Future<void> clearUserScope() async {
    await _prefs.remove(_keyToken);
    await _prefs.remove(_keyRefreshToken);
    await _prefs.remove(_keyUserData);
    await _prefs.remove(_keyFavouriteStations);
    await _prefs.remove(_keyCachedStations);
    await _prefs.remove(_keyPendingEndCall);
    await _prefs.setBool(_keyIsLoggedIn, false);
  }
}
