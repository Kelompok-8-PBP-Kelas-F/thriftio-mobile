import 'package:flutter/material.dart';

/// Palet warna primitif Thrift.io (selaras dengan styles.css & Figma Design System).
abstract final class AppColors {
  // Light primitives
  static const cream50 = Color(0xFFFFFDF7);
  static const cream100 = Color(0xFFFBF1D5);
  static const cream200 = Color(0xFFF3E6C4);
  static const cream300 = Color(0xFFE5D5AD);
  static const mustard400 = Color(0xFFF7D26A);
  static const mustard = Color(0xFFF2C14E);
  static const mustard600 = Color(0xFFE7BC55);
  static const forest950 = Color(0xFF0F2A20);
  static const forest = Color(0xFF1F4A3A);
  static const sage = Color(0xFF86A981);
  static const orange = Color(0xFFE2652B);
  static const orangeLight = Color(0xFFF08A53);
  static const ink = Color(0xFF121212);
  static const muted = Color(0xFF5C4A1A);

  // Dark primitives
  static const darkCanvas = Color(0xFF151A15);
  static const darkSurface = Color(0xFF242C24);
  static const darkSurfaceAlt = Color(0xFF2D372D);
  static const darkMuted = Color(0xFFC2B58E);
  static const darkLine = Color(0xFFD6C99F);
  static const darkShadow = Color(0xFF080B09);

  // Alias kompatibilitas kode lama
  static const cream = cream100;
}

/// Semantic color tokens untuk mode Light & Dark (mirror dari Figma Variables).
@immutable
class ThriftioColors extends ThemeExtension<ThriftioColors> {
  const ThriftioColors({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.mustard,
    required this.hero,
    required this.accent,
    required this.category,
    required this.textPrimary,
    required this.textSecondary,
    required this.textOnHero,
    required this.textOnHeroAccent,
    required this.textOnAccent,
    required this.border,
    required this.shadow,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color mustard;
  final Color hero;
  final Color accent;
  final Color category;
  final Color textPrimary;
  final Color textSecondary;
  final Color textOnHero;
  final Color textOnHeroAccent;
  final Color textOnAccent;
  final Color border;
  final Color shadow;

  static const light = ThriftioColors(
    canvas: AppColors.cream100,
    surface: AppColors.cream50,
    surfaceAlt: AppColors.cream200,
    mustard: AppColors.mustard,
    hero: AppColors.forest,
    accent: AppColors.orange,
    category: AppColors.sage,
    textPrimary: AppColors.ink,
    textSecondary: AppColors.muted,
    textOnHero: AppColors.cream100,
    textOnHeroAccent: AppColors.mustard400,
    textOnAccent: Colors.white,
    border: AppColors.ink,
    shadow: AppColors.ink,
  );

  static const dark = ThriftioColors(
    canvas: AppColors.darkCanvas,
    surface: AppColors.darkSurface,
    surfaceAlt: AppColors.darkSurfaceAlt,
    mustard: AppColors.mustard600,
    hero: AppColors.forest950,
    accent: AppColors.orangeLight,
    category: AppColors.sage,
    textPrimary: AppColors.cream200,
    textSecondary: AppColors.darkMuted,
    textOnHero: AppColors.cream100,
    textOnHeroAccent: AppColors.mustard400,
    textOnAccent: AppColors.darkCanvas,
    border: AppColors.darkLine,
    shadow: AppColors.darkShadow,
  );

  @override
  ThriftioColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? mustard,
    Color? hero,
    Color? accent,
    Color? category,
    Color? textPrimary,
    Color? textSecondary,
    Color? textOnHero,
    Color? textOnHeroAccent,
    Color? textOnAccent,
    Color? border,
    Color? shadow,
  }) {
    return ThriftioColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      mustard: mustard ?? this.mustard,
      hero: hero ?? this.hero,
      accent: accent ?? this.accent,
      category: category ?? this.category,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textOnHero: textOnHero ?? this.textOnHero,
      textOnHeroAccent: textOnHeroAccent ?? this.textOnHeroAccent,
      textOnAccent: textOnAccent ?? this.textOnAccent,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  ThriftioColors lerp(ThemeExtension<ThriftioColors>? other, double t) {
    if (other is! ThriftioColors) return this;
    return ThriftioColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      mustard: Color.lerp(mustard, other.mustard, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      category: Color.lerp(category, other.category, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textOnHero: Color.lerp(textOnHero, other.textOnHero, t)!,
      textOnHeroAccent: Color.lerp(textOnHeroAccent, other.textOnHeroAccent, t)!,
      textOnAccent: Color.lerp(textOnAccent, other.textOnAccent, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension ThriftioColorsX on BuildContext {
  ThriftioColors get thriftColors =>
      Theme.of(this).extension<ThriftioColors>() ?? ThriftioColors.light;
}

abstract final class AppTheme {
  static ThemeData get light => _buildTheme(
    brightness: Brightness.light,
    tokens: ThriftioColors.light,
  );

  static ThemeData get dark => _buildTheme(
    brightness: Brightness.dark,
    tokens: ThriftioColors.dark,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required ThriftioColors tokens,
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: tokens.mustard,
      brightness: brightness,
      surface: tokens.surface,
      primary: tokens.accent,
      secondary: tokens.hero,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvas,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.canvas,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        indicatorColor: tokens.mustard,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? tokens.textPrimary : tokens.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 20,
            color: selected ? AppColors.ink : tokens.textSecondary,
          );
        }),
      ),
    );
  }
}
