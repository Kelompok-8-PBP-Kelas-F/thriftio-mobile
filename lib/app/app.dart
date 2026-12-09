import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/main_shell.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/app/theme_controller.dart';
import 'package:thriftio_mobile/features/auth/pages/login_page.dart';
import 'package:thriftio_mobile/features/auth/pages/onboarding_page.dart';
import 'package:thriftio_mobile/features/auth/pages/register_page.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/features/profile/pages/profile_page.dart';
import 'package:thriftio_mobile/features/profile/services/profile_service.dart';

class ThriftioApp extends StatefulWidget {
  const ThriftioApp({
    super.key,
    this.authController,
    this.marketplaceService,
    this.eventService,
    this.profileService,
    this.initialRoute,
  });

  final AuthController? authController;
  final MarketplaceService? marketplaceService;
  final EventService? eventService;
  final ProfileService? profileService;
  final String? initialRoute;

  @override
  State<ThriftioApp> createState() => _ThriftioAppState();
}

class _ThriftioAppState extends State<ThriftioApp> {
  final ThemeController _themeController = ThemeController();
  late final AuthController _authController =
      widget.authController ?? AuthController();
  late final bool _ownsAuthController = widget.authController == null;

  @override
  void dispose() {
    _themeController.dispose();
    if (_ownsAuthController) {
      _authController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _authController,
      child: ThemeScope(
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
              initialRoute: widget.initialRoute ?? AppRoutes.root,
              routes: {
                AppRoutes.root: (_) => const OnboardingPage(),
                AppRoutes.home: (_) => MainShell(
                  marketplaceService: widget.marketplaceService,
                  eventService: widget.eventService,
                ),
                AppRoutes.login: (_) => const LoginPage(),
                AppRoutes.register: (_) => const RegisterPage(),
                AppRoutes.profile: (_) => ProfilePage(
                  profileService: widget.profileService,
                  marketplaceService: widget.marketplaceService,
                ),
              },
            );
          },
        ),
      ),
    );
  }
}
