import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/widgets/auth_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  void _enterAsGuest(BuildContext context) {
    AuthScope.maybeOf(context)?.enterGuestMode();
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Scaffold(
      backgroundColor: c.hero,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.mustard,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: c.border, width: 1.5),
                          ),
                          child: const Text(
                            't.',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              height: 1,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Thrift.io',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: c.textOnHero,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        NeoPill(
                          label: '100% Preloved',
                          backgroundColor: c.category,
                          foregroundColor: AppColors.ink,
                        ),
                        NeoPill(
                          label: 'Slow Fashion',
                          backgroundColor: c.mustard,
                          foregroundColor: AppColors.ink,
                        ),
                        NeoPill(
                          label: 'Eco-Friendly',
                          backgroundColor: c.accent,
                          foregroundColor: c.textOnAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Gaya yang dikurasi,\nbumi yang terjaga.',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 34 / 28,
                        letterSpacing: -0.5,
                        color: c.textOnHero,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Marketplace preloved pilihan, bazar thrift terdekat, komunitas mode, dan outfit builder dalam satu aplikasi.',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        height: 21 / 14,
                        color: c.textOnHeroAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    NeoCard(
                      backgroundColor: c.mustard,
                      borderRadius: 16,
                      shadowOffset: 3,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.checkroom_outlined,
                            size: 36,
                            color: AppColors.ink,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Curated Thrift Ecosystem',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    height: 22 / 16,
                                    color: AppColors.ink,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Beli preloved · Ikut bazar · Mix & match outfit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    height: 18 / 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _OnboardingStatCard(
                            value: '1.200+',
                            label: 'Barang Preloved',
                            backgroundColor: c.surface,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OnboardingStatCard(
                            value: '24',
                            label: 'Bazar Bulan Ini',
                            backgroundColor: c.category,
                            forceDarkInk: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OnboardingStatCard(
                            value: '4 Slot',
                            label: 'Outfit Builder',
                            backgroundColor: c.surfaceAlt,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(color: c.border, width: 2),
                  left: BorderSide(color: c.border, width: 2),
                  right: BorderSide(color: c.border, width: 2),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AuthSubmitButton(
                        label: 'Daftar Sekarang',
                        variant: NeoButtonVariant.primary,
                        onPressed: () => authButtonTap(
                          () =>
                              Navigator.of(context)
                                  .pushNamed(AppRoutes.register),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AuthSubmitButton(
                        label: 'Sudah punya akun? Masuk',
                        variant: NeoButtonVariant.outline,
                        onPressed: () => authButtonTap(
                          () =>
                              Navigator.of(context).pushNamed(AppRoutes.login),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () =>
                            authButtonTap(() => _enterAsGuest(context)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 15,
                          ),
                          child: Text(
                            'Jelajahi sebagai Tamu →',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 16 / 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingStatCard extends StatelessWidget {
  const _OnboardingStatCard({
    required this.value,
    required this.label,
    required this.backgroundColor,
    this.forceDarkInk = false,
  });

  final String value;
  final String label;
  final Color backgroundColor;
  final bool forceDarkInk;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final titleColor = forceDarkInk ? AppColors.ink : c.textPrimary;
    final subColor = forceDarkInk ? AppColors.muted : c.textSecondary;

    return NeoCard(
      backgroundColor: backgroundColor,
      borderRadius: 12,
      shadowOffset: 2,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }
}
