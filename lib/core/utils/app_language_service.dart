import 'package:flutter/foundation.dart';

class AppLanguageService {
  static final AppLanguageService instance = AppLanguageService._init();
  AppLanguageService._init();

  // Notificador reactivo del idioma
  final ValueNotifier<String> languageNotifier = ValueNotifier('es');

  String get currentLanguage => languageNotifier.value;
  bool get isSpanish => languageNotifier.value == 'es';

  void setLanguage(String code) {
    if (code == 'es' || code == 'en') {
      languageNotifier.value = code;
    }
  }
}
