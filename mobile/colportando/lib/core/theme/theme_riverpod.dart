import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _themeStorageKey = 'colportando_theme_mode';
const _storage = FlutterSecureStorage();

class ThemeModeReadyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markReady() {
    if (!state) state = true;
  }
}

final themeModeReadyProvider = NotifierProvider<ThemeModeReadyNotifier, bool>(
  ThemeModeReadyNotifier.new,
);

// Lee y persiste el modo de tema elegido por el usuario (sistema, claro u oscuro).
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    unawaited(_loadSaved());
    return ThemeMode.system;
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await _storage.read(key: _themeStorageKey);
      if (saved == 'light') state = ThemeMode.light;
      if (saved == 'dark') state = ThemeMode.dark;
    } finally {
      ref.read(themeModeReadyProvider.notifier).markReady();
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _storage.write(key: _themeStorageKey, value: value);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
