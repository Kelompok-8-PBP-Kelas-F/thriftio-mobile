import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';

/// Kartu bergaya Refined Neo-Brutalist khas Thrift.io (border tegas + hard offset shadow).
class NeoCard extends StatelessWidget {
  const NeoCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 14,
    this.shadowOffset = 3,
    this.onTap,
  });

  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double shadowOffset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final box = Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? c.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: c.border, width: 1.5),
        boxShadow: shadowOffset > 0
            ? [
                BoxShadow(
                  color: c.shadow,
                  offset: Offset(shadowOffset, shadowOffset),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

enum NeoButtonVariant { primary, mustard, forest, outline }

/// Tombol utama Thrift.io dengan 4 varian yang cocok dengan Figma Mobile / Button.
class NeoButton extends StatelessWidget {
  const NeoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = NeoButtonVariant.primary,
    this.icon,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final NeoButtonVariant variant;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final (bg, fg, hasShadow) = switch (variant) {
      NeoButtonVariant.primary => (c.accent, c.textOnAccent, true),
      NeoButtonVariant.mustard => (c.mustard, AppColors.ink, true),
      NeoButtonVariant.forest => (c.hero, c.textOnHero, true),
      NeoButtonVariant.outline => (c.surface, c.textPrimary, false),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: compact ? 9 : 13,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border, width: 1.5),
            boxShadow: hasShadow
                ? [
                    BoxShadow(
                      color: c.shadow,
                      offset: const Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 15 : 18, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 12.5 : 14,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge / pill kecil untuk kategori, kondisi barang, atau status event.
class NeoPill extends StatelessWidget {
  const NeoPill({
    super.key,
    required this.label,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor ?? c.mustard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border, width: 1.2),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: foregroundColor ?? AppColors.ink,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Logo mark "t." + "Thrift.io" sesuai desain Figma Mobile App.
class ThriftioLogo extends StatelessWidget {
  const ThriftioLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.hero,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.border, width: 1.5),
          ),
          child: Text(
            't.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: c.textOnHero,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Thrift.io',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: c.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}
