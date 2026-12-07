import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:web/web.dart' as web;

/// Pada Flutter Web (CanvasKit), `Image.network` membutuhkan header CORS dari
/// server gambar eksternal. Menggunakan elemen HTML `<img>` via
/// `HtmlElementView.fromTagName` memungkinkan semua URL gambar publik tampil
/// tanpa terblokir CORS browser.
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
        child: HtmlElementView.fromTagName(
          key: ValueKey(imageUrl),
          tagName: 'img',
          onElementCreated: (Object element) {
            final img = element as web.HTMLImageElement;
            img.src = imageUrl;
            img.alt = 'Foto thread forum';
            img.style.width = '100%';
            img.style.height = '100%';
            img.style.objectFit = 'cover';
            img.style.display = 'block';
            img.style.pointerEvents = 'none';
          },
        ),
      ),
    );
  }
}
