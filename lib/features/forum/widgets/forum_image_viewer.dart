import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_network_image.dart';

Future<void> showForumImageViewer(
  BuildContext context, {
  required String imageUrl,
  String? caption,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.85),
    builder: (dialogContext) {
      final c = dialogContext.thriftColors;
      final size = MediaQuery.sizeOf(dialogContext);
      final viewerHeight = (size.height * 0.72).clamp(240.0, 680.0);

      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Tooltip(
                  message: 'Tutup',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(dialogContext).pop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: c.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.border, width: 1.5),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ForumNetworkImage(
                imageUrl: imageUrl,
                height: viewerHeight,
                borderRadius: 14,
                enablePreviewOnTap: false,
                interactiveZoom: true,
                hugImageBounds: true,
              ),
              if (caption != null && caption.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.border, width: 1.5),
                  ),
                  child: Text(
                    caption.trim(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
