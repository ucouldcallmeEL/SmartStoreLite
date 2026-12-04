import 'package:flutter/material.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';

class AppTheme {
  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,

    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.light,
    ),
    extensions: const [
    AppSpacing(
      small: 8,
      medium: 16,
      large: 24,
      extraLarge: 32,
    ),
    ],
  );

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,

    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.dark,
    ),
    extensions: const [
    AppSpacing(
      small: 8,
      medium: 16,
      large: 24,
      extraLarge: 32,
    ),
  ],
  );
}
