import 'package:flutter/material.dart';

/// Controller ringan untuk mengelola ThemeMode (Light / Dark) secara global.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController([super.initialMode = ThemeMode.light]);

  bool get isDark => value == ThemeMode.dark;

  void toggle() {
    value = isDark ? ThemeMode.light : ThemeMode.dark;
  }

  void setMode(ThemeMode mode) {
    value = mode;
  }
}

/// InheritedNotifier agar widget di bawah ThriftioApp bisa membaca & toggle tema.
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope tidak ditemukan di widget tree.');
    return scope!.notifier!;
  }
}
