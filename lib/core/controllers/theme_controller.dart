import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/shared_prefs.dart';

class ThemeController extends GetxController {
  var themeMode = ThemeMode.light.obs; // VA1: light is the default look

  @override
  void onInit() {
    super.onInit();
    _loadTheme();
  }

  void _loadTheme() {
    final userData = SharedPrefs.getUserData();
    final theme = userData?['preferences']?['theme'] ?? 'default';
    themeMode.value = _getThemeMode(theme);
  }

  ThemeMode _getThemeMode(String theme) {
    switch (theme) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.light; // VA1: default to light (client design)
    }
  }

  void setThemeMode(String theme) {
    themeMode.value = _getThemeMode(theme);
    update();
  }

  bool get isDark => themeMode.value == ThemeMode.dark;
}
