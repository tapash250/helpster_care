/// Local preference persistence for Helpster Care (theme mode, language,
/// accessibility text scale, reduced motion, onboarding status, notification
/// switches, and recent global search queries).
///
/// Uses [FlutterSecureStorage] (backed by Android Keystore) with safe
/// fallbacks so headless tests and restricted environments never throw.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Persisted snapshot of non-PHI user experience preferences.
@immutable
class PersistedAppPreferences {
  const PersistedAppPreferences({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'en',
    this.textScaleFactor,
    this.reducedMotion = false,
    this.onboardingCompleted = false,
    this.recentSearches = const <String>[],
  });

  final ThemeMode themeMode;
  final String languageCode;
  final double? textScaleFactor;
  final bool reducedMotion;
  final bool onboardingCompleted;
  final List<String> recentSearches;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'theme_mode': themeMode.name,
    'language_code': languageCode,
    'text_scale_factor': textScaleFactor,
    'reduced_motion': reducedMotion,
    'onboarding_completed': onboardingCompleted,
    'recent_searches': recentSearches,
  };

  factory PersistedAppPreferences.fromJson(Map<String, dynamic> json) {
    final modeName = json['theme_mode'] as String? ?? 'system';
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    final rawScale = json['text_scale_factor'];
    final scale = rawScale is num ? rawScale.toDouble().clamp(0.85, 1.4) : null;
    final rawRecent = json['recent_searches'];
    final recent = rawRecent is List
        ? rawRecent.whereType<String>().take(8).toList()
        : const <String>[];

    return PersistedAppPreferences(
      themeMode: themeMode,
      languageCode: (json['language_code'] as String?) == 'bn' ? 'bn' : 'en',
      textScaleFactor: scale,
      reducedMotion: json['reduced_motion'] == true,
      onboardingCompleted: json['onboarding_completed'] == true,
      recentSearches: recent,
    );
  }
}

/// Safe key-value persistence wrapper for app UI/accessibility preferences.
class AppPreferencesService {
  AppPreferencesService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _prefsKey = 'helpster_ui_preferences_v1';

  final FlutterSecureStorage _storage;

  Future<PersistedAppPreferences> load() async {
    if (kIsWeb) return const PersistedAppPreferences();
    try {
      final raw = await _storage.read(key: _prefsKey);
      if (raw == null || raw.trim().isEmpty) {
        return const PersistedAppPreferences();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return PersistedAppPreferences.fromJson(decoded);
      }
    } catch (_) {
      // Headless test environments or fresh installs safely fall back.
    }
    return const PersistedAppPreferences();
  }

  Future<void> save(PersistedAppPreferences prefs) async {
    if (kIsWeb) return;
    try {
      await _storage.write(key: _prefsKey, value: jsonEncode(prefs.toJson()));
    } catch (_) {
      // Non-fatal in headless test environments.
    }
  }

  Future<void> clear() async {
    if (kIsWeb) return;
    try {
      await _storage.delete(key: _prefsKey);
    } catch (_) {}
  }
}
