import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/widgets/auth_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final auth = AuthScope.of(context);
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: user != null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NeoCard(
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.mustard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.border, width: 1.5),
                          ),
                          child: Text(
                            user.username.isNotEmpty
                                ? user.username[0].toUpperCase()
                                : 'T',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.username,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              if (user.email.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  user.email,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthSubmitButton(
                    label: 'Keluar',
                    variant: NeoButtonVariant.primary,
                    onPressed: () async {
                      await auth.logout();
                      if (!context.mounted) return;
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.root,
                        (_) => false,
                      );
                    },
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NeoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mode Tamu',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Masuk atau buat akun Thrift.io untuk menyimpan wishlist, ikut diskusi forum, dan membangun outfit.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 19 / 13,
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        AuthSubmitButton(
                          label: 'Masuk',
                          variant: NeoButtonVariant.primary,
                          onPressed: () =>
                              Navigator.of(context).pushNamed(AppRoutes.login),
                        ),
                        const SizedBox(height: 10),
                        AuthSubmitButton(
                          label: 'Daftar Sekarang',
                          variant: NeoButtonVariant.mustard,
                          onPressed: () => Navigator.of(context)
                              .pushNamed(AppRoutes.register),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
