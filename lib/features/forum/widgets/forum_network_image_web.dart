import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:web/web.dart' as web;

/// Pada Flutter Web (CanvasKit), `Image.network` membutuhkan header CORS dari
/// server gambar eksternal. Menggunakan HTML `<div>` + `<img>` dengan
/// `referrerPolicy = 'no-referrer'` via `HtmlElementView.fromTagName` membuat
/// semua URL gambar eksternal (termasuk CDN seperti LinkedIn) tampil tanpa
/// terblokir CORS dan tanpa tertutup layer CanvasKit.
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

  String _toCssHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final borderHex = _toCssHex(c.border);
    final bgHex = _toCssHex(c.surfaceAlt);

    return SizedBox(
      width: double.infinity,
      height: height,
      child: HtmlElementView.fromTagName(
        key: ValueKey('$imageUrl|$borderHex|$bgHex'),
        tagName: 'div',
        onElementCreated: (Object element) {
          final div = element as web.HTMLDivElement;
          div.style.width = '100%';
          div.style.height = '100%';
          div.style.overflow = 'hidden';
          div.style.borderRadius = '${borderRadius}px';
          div.style.boxSizing = 'border-box';
          div.style.border = '1.5px solid $borderHex';
          div.style.backgroundColor = bgHex;
          div.style.pointerEvents = 'none';

          final img = web.HTMLImageElement()
            ..src = imageUrl
            ..alt = 'Foto thread forum'
            ..referrerPolicy = 'no-referrer';
          img.style.width = '100%';
          img.style.height = '100%';
          img.style.objectFit = 'cover';
          img.style.display = 'block';
          img.style.pointerEvents = 'none';

          div.append(img);
        },
      ),
    );
  }
}
