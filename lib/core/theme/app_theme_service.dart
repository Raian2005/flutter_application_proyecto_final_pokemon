import 'package:flutter/material.dart';

class AppThemeService {
  static final AppThemeService instance = AppThemeService._init();
  AppThemeService._init();

  final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

  ThemeMode get currentThemeMode => themeNotifier.value;

  void setThemeMode(ThemeMode mode) {
    themeNotifier.value = mode;
  }
}
