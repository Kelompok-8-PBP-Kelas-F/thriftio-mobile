import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

enum _OutfitCategory {
  headwear('Topi'),
  tops('Atasan'),
  bottoms('Bawahan'),
  shoes('Sepatu');

  const _OutfitCategory(this.title);

  final String title;
}

class _OutfitImage {
  const _OutfitImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

class OutfitBuilderPage extends StatefulWidget {
  const OutfitBuilderPage({super.key});

  @override
  State<OutfitBuilderPage> createState() => _OutfitBuilderPageState();
}

class _OutfitBuilderPageState extends State<OutfitBuilderPage> {
  final Map<_OutfitCategory, List<_OutfitImage>> _images = {
    for (final category in _OutfitCategory.values) category: [],
  };
  final Map<_OutfitCategory, int?> _selectedItems = {
    for (final category in _OutfitCategory.values) category: null,
  };

  void _changeItem(_OutfitCategory category, int direction) {
    final selected = _selectedItems[category];
    final images = _images[category]!;
    if (selected == null || images.isEmpty) return;

    HapticFeedback.selectionClick();
    setState(() {
      _selectedItems[category] =
          (selected + direction + images.length) % images.length;
    });
  }

  Future<void> _addItem(_OutfitCategory category) async {
    try {
      // Custom extensions open the system file browser, including cloud providers.
      final file = await FilePicker.pickFile(
        dialogTitle: 'Pilih gambar ${category.title}',
        type: FileType.custom,
        allowedExtensions: const [
          'jpg',
          'jpeg',
          'png',
          'gif',
          'webp',
          'bmp',
          'heic',
          'heif',
          'avif',
          'tif',
          'tiff',
        ],
      );
      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showPickerError('File gambar yang dipilih kosong.');
        return;
      }

      HapticFeedback.selectionClick();
      setState(() {
        final images = _images[category]!;
        images.add(_OutfitImage(name: file.name, bytes: bytes));
        _selectedItems[category] = images.length - 1;
      });
    } on PlatformException catch (error) {
      _showPickerError(error.message ?? 'Tidak dapat membuka pemilih gambar.');
    } on FileSystemException catch (error) {
      _showPickerError(error.message);
    }
  }

  void _showPickerError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal menambahkan gambar: $message')),
    );
  }

  void _deleteItem(_OutfitCategory category) {
    final selected = _selectedItems[category];
    if (selected == null) return;

    HapticFeedback.selectionClick();
    final images = [..._images[category]!];
    images.removeAt(selected);
    setState(() {
      _images[category] = images;
      _selectedItems[category] = images.isEmpty
          ? null
          : selected >= images.length
          ? images.length - 1
          : selected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.thriftColors;

    return Scaffold(
      appBar: const ThriftioAppBar(title: 'Outfit Builder'),
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    border: Border.all(color: AppColors.ink, width: 1.5),
                  ),
                  child: CustomPaint(
                    painter: _CanvasGridPainter(),
                    child: Column(
                      children: [
                        for (final category in _OutfitCategory.values)
                          Expanded(
                            child: _OutfitRow(
                              category: category,
                              images: _images[category]!,
                              selectedItem: _selectedItems[category],
                              onPrevious: () => _changeItem(category, -1),
                              onNext: () => _changeItem(category, 1),
                              onAdd: () => _addItem(category),
                              onDelete: () => _deleteItem(category),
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
      ),
    );
  }
}

class _OutfitRow extends StatelessWidget {
  const _OutfitRow({
    required this.category,
    required this.images,
    required this.selectedItem,
    required this.onPrevious,
    required this.onNext,
    required this.onAdd,
    required this.onDelete,
  });

  final _OutfitCategory category;
  final List<_OutfitImage> images;
  final int? selectedItem;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onAdd;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final item = selectedItem == null ? null : images[selectedItem!];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ArrowButton(
          tooltip: 'Sebelumnya: ${category.title}',
          onPressed: selectedItem == null ? null : onPrevious,
        ),
        const SizedBox(width: 14),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PopupMenuButton<String>(
              key: ValueKey('outfit-slot-${category.name}'),
              tooltip: '${category.title}: tambah atau hapus item',
              padding: EdgeInsets.zero,
              onSelected: (action) {
                if (action == 'add') onAdd();
                if (action == 'delete') onDelete();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'add',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.add),
                    title: Text('Tambah gambar'),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  enabled: item != null,
                  child: const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline),
                    title: Text('Hapus gambar'),
                  ),
                ),
              ],
              child: Container(
                width: 124,
                height: 104,
                decoration: BoxDecoration(
                  color: AppColors.cream100,
                  border: Border.all(color: AppColors.ink, width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: AppColors.ink, offset: Offset(3, 3)),
                  ],
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item == null)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 34,
                            color: AppColors.ink,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tambah gambar',
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    else
                      Image.memory(
                        item.bytes,
                        fit: BoxFit.contain,
                        cacheWidth: 384,
                        cacheHeight: 384,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.broken_image_outlined,
                              size: 34,
                              color: AppColors.ink,
                            ),
                      ),
                    Positioned(
                      top: 4,
                      left: 4,
                      child: _ImageBadge(text: category.title),
                    ),
                    if (item != null)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: _ImageBadge(
                          text: '${selectedItem! + 1}/${images.length}',
                        ),
                      ),
                    if (item != null)
                      Positioned(
                        bottom: 4,
                        left: 4,
                        right: 4,
                        child: _ImageBadge(text: item.name),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 14),
        _ArrowButton(
          tooltip: 'Berikutnya: ${category.title}',
          onPressed: selectedItem == null ? null : onNext,
        ),
      ],
    );
  }
}

class _ImageBadge extends StatelessWidget {
  const _ImageBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 112),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      color: AppColors.ink.withValues(alpha: 0.75),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.cream50,
          disabledBackgroundColor: AppColors.cream50,
          foregroundColor: AppColors.ink,
          disabledForegroundColor: AppColors.ink,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: AppColors.ink),
          ),
        ),
        icon: Icon(
          tooltip.startsWith('Sebelumnya')
              ? Icons.chevron_left
              : Icons.chevron_right,
          size: 22,
        ),
      ),
    );
  }
}

class _CanvasGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.cream100.withValues(alpha: 0.06)
      ..strokeWidth = 0.7;
    const spacing = 22.0;

    for (var x = 0.0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
