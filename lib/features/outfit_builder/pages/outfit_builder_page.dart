import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';

enum _OutfitCategory {
  headwear('Topi'),
  tops('Atasan'),
  bottoms('Bawahan'),
  shoes('Sepatu');

  const _OutfitCategory(this.title);

  final String title;
}

class _OutfitItem {
  const _OutfitItem(this.name, this.icon);

  final String name;
  final IconData icon;
}

const _itemsByCategory = <_OutfitCategory, List<_OutfitItem>>{
  _OutfitCategory.headwear: [
    _OutfitItem('Baseball cap', Icons.sports_baseball_outlined),
    _OutfitItem('Bucket hat', Icons.face_retouching_natural_outlined),
    _OutfitItem('Beanie', Icons.emoji_people_outlined),
  ],
  _OutfitCategory.tops: [
    _OutfitItem('Work jacket', Icons.checkroom_outlined),
    _OutfitItem('Graphic tee', Icons.dry_cleaning_outlined),
    _OutfitItem('Knit sweater', Icons.checkroom_outlined),
  ],
  _OutfitCategory.bottoms: [
    _OutfitItem('Fatigue pants', Icons.straighten_outlined),
    _OutfitItem('Denim jeans', Icons.straighten_outlined),
    _OutfitItem('Pleated trousers', Icons.straighten_outlined),
  ],
  _OutfitCategory.shoes: [
    _OutfitItem('Loafers', Icons.directions_walk_outlined),
    _OutfitItem('Sneakers', Icons.directions_run_outlined),
    _OutfitItem('Canvas shoes', Icons.directions_walk_outlined),
  ],
};

class OutfitBuilderPage extends StatefulWidget {
  const OutfitBuilderPage({super.key});

  @override
  State<OutfitBuilderPage> createState() => _OutfitBuilderPageState();
}

class _OutfitBuilderPageState extends State<OutfitBuilderPage> {
  final Map<_OutfitCategory, int?> _selectedItems = {
    for (final category in _OutfitCategory.values) category: null,
  };

  void _changeItem(_OutfitCategory category, int direction) {
    final selected = _selectedItems[category];
    if (selected == null) return;

    final items = _itemsByCategory[category]!;
    setState(() {
      _selectedItems[category] =
          (selected + direction + items.length) % items.length;
    });
  }

  Future<void> _addItem(_OutfitCategory category) async {
    final items = _itemsByCategory[category]!;
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Tambah ${category.title}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (var index = 0; index < items.length; index++)
              ListTile(
                leading: Icon(items[index].icon),
                title: Text(items[index].name),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () => Navigator.pop(context, index),
              ),
          ],
        ),
      ),
    );

    if (selected != null && mounted) {
      setState(() => _selectedItems[category] = selected);
    }
  }

  void _deleteItem(_OutfitCategory category) {
    setState(() => _selectedItems[category] = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.thriftColors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'OUTFIT BUILDER',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
    required this.selectedItem,
    required this.onPrevious,
    required this.onNext,
    required this.onAdd,
    required this.onDelete,
  });

  final _OutfitCategory category;
  final int? selectedItem;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onAdd;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final items = _itemsByCategory[category]!;
    final item = selectedItem == null ? null : items[selectedItem!];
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
                    title: Text('Tambah item'),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  enabled: item != null,
                  child: const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline),
                    title: Text('Hapus item'),
                  ),
                ),
              ],
              child: Container(
                width: 124,
                height: 104,
                decoration: BoxDecoration(
                  color: item == null ? AppColors.cream100 : AppColors.mustard,
                  border: Border.all(color: AppColors.ink, width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: AppColors.ink, offset: Offset(3, 3)),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item == null
                          ? '0/${items.length}'
                          : '${selectedItem! + 1}/${items.length}',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Icon(
                      item?.icon ?? Icons.add_photo_alternate_outlined,
                      size: 34,
                      color: AppColors.ink,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item?.name ?? 'Tambah item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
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
          foregroundColor: AppColors.ink,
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
