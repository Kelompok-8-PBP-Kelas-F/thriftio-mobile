import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/main_shell.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/app/theme_controller.dart';
import 'package:thriftio_mobile/features/profile/pages/profile_page.dart';

class ThriftioApp extends StatefulWidget {
  const ThriftioApp({super.key});

  @override
  State<ThriftioApp> createState() => _ThriftioAppState();
}

class _ThriftioAppState extends State<ThriftioApp> {
  final ThemeController _themeController = ThemeController();

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _themeController,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: _themeController,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'Thrift.io',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            routes: {
              AppRoutes.root: (_) => const MainShell(),
              AppRoutes.profile: (_) => const ProfilePage(),
            },
          );
        },
      ),
    );
  }
}
