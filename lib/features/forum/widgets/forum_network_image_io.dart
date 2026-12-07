import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';

class ForumNetworkImage extends StatelessWidget {
  const ForumNetworkImage({
    super.key,
    required this.imageUrl,
    this.height = 180,
    this.borderRadius = 10,
  });

  final String imageUrl;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: c.border, width: 1.2),
        ),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          width: double.infinity,
          height: height,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.hero,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  size: 26,
                  color: c.textSecondary,
                ),
                const SizedBox(height: 4),
                Text(
                  'Gambar tidak dapat dimuat',
                  style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
