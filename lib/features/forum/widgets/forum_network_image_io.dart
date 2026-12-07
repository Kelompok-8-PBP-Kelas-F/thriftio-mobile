import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_image_viewer.dart';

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

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    Widget imageWidget = Image.network(
      imageUrl,
      fit: BoxFit.contain,
      width: hugImageBounds ? null : double.infinity,
      height: hugImageBounds ? null : height,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return SizedBox(
          width: hugImageBounds ? height : double.infinity,
          height: height,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: c.hero,
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => SizedBox(
        width: double.infinity,
        height: height,
        child: Center(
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
    );

    if (interactiveZoom) {
      imageWidget = InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: imageWidget,
      );
    }

    final Widget frame;
    if (hugImageBounds) {
      frame = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: c.border, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  imageWidget,
                  if (enablePreviewOnTap)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.fullscreen_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    } else {
      frame = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: c.border, width: 1.2),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              imageWidget,
              if (enablePreviewOnTap)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fullscreen_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (!enablePreviewOnTap) return frame;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => showForumImageViewer(
          context,
          imageUrl: imageUrl,
          caption: caption,
        ),
        child: frame,
      ),
    );
  }
}
