import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';

/// Header bersama untuk halaman utama tiap modul.
class ThriftioAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ThriftioAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        'Thrift.io',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.person),
          tooltip: 'Profil',
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.profile),
        ),
      ],
    );
  }
}
