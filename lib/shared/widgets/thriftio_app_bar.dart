import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/app/theme_controller.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

/// Header bersama untuk halaman utama tiap modul (dengan toggle Dark Mode & Profil).
class ThriftioAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ThriftioAppBar({super.key, this.title});

  /// Jika null, menampilkan logo brand Thrift.io.
  final String? title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final themeController = ThemeScope.of(context);
    final isDark = themeController.isDark;

    return AppBar(
      titleSpacing: 16,
      title: title == null
          ? const ThriftioLogo()
          : Text(
              title!,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _CircleActionButton(
            tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
            icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            backgroundColor: c.surface,
            iconColor: c.textPrimary,
            borderColor: c.border,
            onTap: themeController.toggle,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: _CircleActionButton(
            tooltip: 'Profil',
            icon: Icons.person_outline_rounded,
            backgroundColor: c.hero,
            iconColor: c.textOnHero,
            borderColor: c.border,
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
          ),
        ),
      ],
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.tooltip,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.borderColor,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
      ),
    );
  }
}
