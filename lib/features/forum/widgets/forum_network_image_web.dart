import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_image_viewer.dart';
import 'package:web/web.dart' as web;

/// Pada Flutter Web (CanvasKit), `Image.network` membutuhkan header CORS dari
/// server gambar eksternal. Menggunakan HTML `<div>` + `<img>` dengan
/// `referrerPolicy = 'no-referrer'` dan `object-fit: contain` via
/// `HtmlElementView.fromTagName` membuat gambar fit ke batas vertikal tanpa
/// terpotong dan tampil tanpa terblokir CORS.
class ForumNetworkImage extends StatelessWidget {
  const ForumNetworkImage({
    super.key,
    required this.imageUrl,
    this.caption,
    this.height = 180,
    this.borderRadius = 10,
    this.enablePreviewOnTap = true,
    this.interactiveZoom = false,
    this.hugImageBounds = false,
  });

  final String imageUrl;
  final String? caption;
  final double height;
  final double borderRadius;
  final bool enablePreviewOnTap;
  final bool interactiveZoom;
  final bool hugImageBounds;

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

    final platformImage = SizedBox(
      width: double.infinity,
      height: height,
      child: HtmlElementView.fromTagName(
        key: ValueKey('$imageUrl|$borderHex|$bgHex|$height|$hugImageBounds'),
        tagName: 'div',
        onElementCreated: (Object element) {
          final div = element as web.HTMLDivElement;
          div.style.width = '100%';
          div.style.height = '100%';
          div.style.display = 'flex';
          div.style.alignItems = 'center';
          div.style.justifyContent = 'center';
          div.style.overflow = 'hidden';
          div.style.boxSizing = 'border-box';
          div.style.pointerEvents = 'none';

          final img = web.HTMLImageElement()
            ..src = imageUrl
            ..alt = 'Foto thread forum'
            ..referrerPolicy = 'no-referrer';
          img.style.maxWidth = '100%';
          img.style.maxHeight = '100%';
          img.style.objectFit = 'contain';
          img.style.display = 'block';
          img.style.pointerEvents = 'none';

          if (hugImageBounds) {
            div.style.backgroundColor = 'transparent';
            div.style.border = 'none';
            div.style.borderRadius = '0';

            img.style.width = 'auto';
            img.style.height = 'auto';
            img.style.borderRadius = '${borderRadius}px';
            img.style.border = '1.5px solid $borderHex';
            img.style.boxSizing = 'border-box';
            img.style.backgroundColor = bgHex;
          } else {
            div.style.borderRadius = '${borderRadius}px';
            div.style.border = '1.5px solid $borderHex';
            div.style.backgroundColor = bgHex;

            img.style.height = '100%';
            img.style.width = 'auto';
          }

          div.append(img);
        },
      ),
    );

    if (!enablePreviewOnTap) return platformImage;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showForumImageViewer(
          context,
          imageUrl: imageUrl,
          caption: caption,
        ),
        child: platformImage,
      ),
    );
  }
}
