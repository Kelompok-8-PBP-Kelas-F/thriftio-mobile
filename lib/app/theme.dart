import 'package:flutter/material.dart';

abstract final class AppColors {
  static const mustard = Color(0xFFF4C34E);
  static const forest = Color(0xFF1E4A3C);
  static const cream = Color(0xFFFFF5DA);
  static const orange = Color(0xFFE86124);
  static const ink = Color(0xFF111111);
}

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.mustard),
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.forest,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.mustard,
      foregroundColor: AppColors.ink,
    ),
  );
}
