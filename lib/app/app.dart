import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/main_shell.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/profile/pages/profile_page.dart';

class ThriftioApp extends StatelessWidget {
  const ThriftioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thrift.io',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routes: {
        AppRoutes.root: (_) => const MainShell(),
        AppRoutes.profile: (_) => const ProfilePage(),
      },
    );
  }
}
