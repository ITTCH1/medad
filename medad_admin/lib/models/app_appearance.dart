import 'package:flutter/material.dart';

class AppAppearance {
  const AppAppearance({
    this.themeMode = ThemeMode.light,
    this.accentColor = const Color(0xFF168C83),
    this.backgroundColor,
    this.foregroundColor,
    this.themePreset = 'Medad',
  });

  final ThemeMode themeMode;
  final Color accentColor;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final String themePreset;

  AppAppearance copyWith({
    ThemeMode? themeMode,
    Color? accentColor,
    Color? backgroundColor,
    Color? foregroundColor,
    bool resetBackgroundColor = false,
    bool resetForegroundColor = false,
    String? themePreset,
  }) {
    return AppAppearance(
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
      backgroundColor: resetBackgroundColor
          ? null
          : backgroundColor ?? this.backgroundColor,
      foregroundColor: resetForegroundColor
          ? null
          : foregroundColor ?? this.foregroundColor,
      themePreset: themePreset ?? this.themePreset,
    );
  }
}
