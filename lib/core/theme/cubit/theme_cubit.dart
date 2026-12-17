import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../storage/settings_storage.dart';

class ThemeState extends Equatable {
  final ThemeMode themeMode;

  const ThemeState({required this.themeMode});

  @override
  List<Object?> get props => [themeMode];
}

class ThemeCubit extends Cubit<ThemeState> {
  final SettingsStorage storage;

  ThemeCubit({
    required this.storage,
    required ThemeMode initialThemeMode,
  }) : super(ThemeState(themeMode: initialThemeMode));

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) return;

    // Optimistic UI update: emit immediately for instant theme switch.
    emit(ThemeState(themeMode: mode));

    // Persist in background without blocking the UI.
    unawaited(_persistThemeMode(mode));
  }

  Future<void> _persistThemeMode(ThemeMode mode) async {
    final modeString = switch (mode) {
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
    };
    await storage.writeSetting('theme_mode', modeString);
    await storage.writeSetting('dark_mode', mode == ThemeMode.dark);
  }
}
