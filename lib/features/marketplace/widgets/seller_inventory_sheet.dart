import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';
import 'package:thriftio_mobile/features/marketplace/services/marketplace_service.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class SellerInventorySheet extends StatefulWidget {
  const SellerInventorySheet({
    super.key,
    required this.service,
    required this.token,
    required this.categories,
    required this.onChanged,
  });

  final MarketplaceService service;
  final String token;
  final List<MarketplaceCategory> categories;
  final VoidCallback onChanged;

  @override
  State<SellerInventorySheet> createState() => _SellerInventorySheetState();
}

class _SellerInventorySheetState extends State<SellerInventorySheet> {
  late Future<MarketplaceItemPage> _itemsFuture;

  @override
  void initState() {
    super.initState();
    _itemsFuture = widget.service.fetchSellerItems(token: widget.token);
  }

  void _reload() {
    setState(() {
      _itemsFuture = widget.service.fetchSellerItems(token: widget.token);
    });
  }

  Future<void> _openForm({MarketplaceItem? item}) async {
    final result = await showModalBottomSheet<MarketplaceItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.thriftColors.surface,
      showDragHandle: true,
      builder: (context) => MarketplaceItemFormSheet(
        service: widget.service,
        token: widget.token,
        categories: widget.categories,
        initialItem: item,
      ),
    );
    if (result != null && mounted) {
      _reload();
      widget.onChanged();
    }
  }

  Future<void> _deleteItem(MarketplaceItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('Listing "${item.title}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.service.deleteSellerItem(item.id, token: widget.token);
      if (!mounted) return;
      _reload();
      widget.onChanged();
    } on MarketplaceApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Barang jualanku',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                NeoButton(
                  label: 'Tambah barang',
                  icon: Icons.add_rounded,
                  compact: true,
                  variant: NeoButtonVariant.mustard,
                  onPressed: () => _openForm(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FutureBuilder<MarketplaceItemPage>(
              future: _itemsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 44),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  final message = snapshot.error is MarketplaceApiException
                      ? (snapshot.error! as MarketplaceApiException).message
                      : 'Barang jualan tidak dapat dimuat.';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        NeoButton(
                          label: 'Coba Lagi',
                          compact: true,
                          onPressed: _reload,
                        ),
                      ],
                    ),
                  );
                }

                final items = snapshot.data!.items;
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 34),
                    child: Center(
                      child: Text(
                        'Kamu belum memiliki listing.',
                        style: TextStyle(color: c.textSecondary),
                      ),
                    ),
                  );
                }

                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.58,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => Divider(color: c.surfaceAlt),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: _SellerItemThumbnail(item: item),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${_formatPrice(item.price)} · '
                          '${item.isAvailable ? 'Tersedia' : 'Terjual'}',
                          style: TextStyle(color: c.textSecondary),
                        ),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Aksi ${item.title}',
                          onSelected: (action) {
                            if (action == 'edit') _openForm(item: item);
                            if (action == 'delete') _deleteItem(item);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class MarketplaceItemFormSheet extends StatefulWidget {
  const MarketplaceItemFormSheet({
    super.key,
    required this.service,
    required this.token,
    required this.categories,
    this.initialItem,
  });

  final MarketplaceService service;
  final String token;
  final List<MarketplaceCategory> categories;
  final MarketplaceItem? initialItem;

  bool get isEditing => initialItem != null;

  @override
  State<MarketplaceItemFormSheet> createState() =>
      _MarketplaceItemFormSheetState();
}

class _MarketplaceItemFormSheetState extends State<MarketplaceItemFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late String? _selectedCategoryId;
  late String _selectedCondition;
  late bool _isAvailable;
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isPickingImage = false;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _titleController = TextEditingController(text: item?.title ?? '');
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _priceController = TextEditingController(
      text: item?.price.replaceFirst(RegExp(r'\.0+$'), '') ?? '',
    );
    _selectedCategoryId =
        widget.categories.any((category) => category.id == item?.categoryId)
        ? item?.categoryId
        : widget.categories.isEmpty
        ? null
        : widget.categories.first.id;
    _selectedCondition = item?.condition ?? 'preloved';
    _isAvailable = item?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() => _isPickingImage = true);
    try {
      final selection = await FilePicker.pickFiles(type: FileType.image);
      if (!mounted || selection.isEmpty) return;
      final file = selection.first;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        setState(() => _submitError = 'File gambar tidak dapat dibaca.');
        return;
      }
      setState(() {
        _imageBytes = bytes;
        _imageName = file.name;
        _submitError = null;
      });
    } on Exception {
      if (mounted) {
        setState(() => _submitError = 'Gagal memilih file gambar.');
      }
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;
    final categoryId = _selectedCategoryId;
    if (categoryId == null) {
      setState(() => _submitError = 'Pilih kategori barang.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final draft = MarketplaceItemDraft(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      price: _priceController.text.trim(),
      condition: _selectedCondition,
      categoryId: categoryId,
      isAvailable: _isAvailable,
      imageBytes: _imageBytes,
      imageName: _imageName,
    );

    try {
      final item = widget.isEditing
          ? await widget.service.updateSellerItem(
              widget.initialItem!.id,
              draft,
              token: widget.token,
            )
          : await widget.service.createSellerItem(draft, token: widget.token);
      if (mounted) Navigator.pop(context, item);
    } on MarketplaceApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = error.message;
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.isEditing ? 'Edit barang' : 'Tambah barang',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                if (_submitError != null) ...[
                  _FormError(message: _submitError!),
                  const SizedBox(height: 12),
                ],
                _SellerField(
                  label: 'Nama barang',
                  child: TextFormField(
                    key: const ValueKey('seller-item-title'),
                    controller: _titleController,
                    maxLength: 200,
                    decoration: _decoration(c, 'Contoh: Vintage Denim Jacket'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama barang wajib diisi.'
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                _SellerField(
                  label: 'Deskripsi',
                  child: TextFormField(
                    key: const ValueKey('seller-item-description'),
                    controller: _descriptionController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: _decoration(c, 'Ceritakan kondisi barang...'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Deskripsi wajib diisi.'
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                _SellerField(
                  label: 'Harga (Rp)',
                  child: TextFormField(
                    key: const ValueKey('seller-item-price'),
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _decoration(c, '150000'),
                    validator: (value) {
                      final price = num.tryParse(value?.trim() ?? '');
                      if (price == null || price <= 0) {
                        return 'Masukkan harga yang valid.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _SellerField(
                  label: 'Kategori',
                  child: DropdownButtonFormField<String>(
                    key: const ValueKey('seller-item-category'),
                    initialValue: _selectedCategoryId,
                    decoration: _decoration(c, 'Pilih kategori'),
                    items: [
                      for (final category in widget.categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedCategoryId = value),
                    validator: (value) =>
                        value == null ? 'Pilih kategori barang.' : null,
                  ),
                ),
                const SizedBox(height: 10),
                _SellerField(
                  label: 'Kondisi',
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCondition,
                    decoration: _decoration(c, 'Pilih kondisi'),
                    items: const [
                      DropdownMenuItem(value: 'new', child: Text('Baru')),
                      DropdownMenuItem(
                        value: 'preloved',
                        child: Text('Preloved'),
                      ),
                      DropdownMenuItem(value: 'used', child: Text('Bekas')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedCondition = value);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Barang masih tersedia',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  value: _isAvailable,
                  onChanged: (value) => setState(() => _isAvailable = value),
                ),
                const SizedBox(height: 8),
                _SellerField(
                  label: 'Foto barang (opsional)',
                  child: _imagePicker(c),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: NeoButton(
                    label: _isSubmitting
                        ? 'Menyimpan...'
                        : widget.isEditing
                        ? 'Simpan perubahan'
                        : 'Publikasikan barang',
                    icon: widget.isEditing
                        ? Icons.check_rounded
                        : Icons.add_rounded,
                    onPressed: _isSubmitting ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imagePicker(ThriftioColors colors) {
    final image = _imageBytes;
    final existingImage = widget.initialItem?.imageUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (image != null || existingImage != null)
          Container(
            height: 150,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: colors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border, width: 1.2),
            ),
            clipBehavior: Clip.antiAlias,
            child: image != null
                ? Image.memory(image, fit: BoxFit.cover)
                : Image.network(
                    existingImage!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.image_not_supported_outlined,
                      size: 40,
                    ),
                  ),
          ),
        OutlinedButton.icon(
          onPressed: _isPickingImage ? null : _pickImage,
          icon: _isPickingImage
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_photo_alternate_outlined),
          label: Text(
            _imageName ?? (existingImage == null ? 'Pilih foto' : 'Ganti foto'),
          ),
        ),
      ],
    );
  }

  InputDecoration _decoration(ThriftioColors colors, String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: colors.border, width: 1.3),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.textSecondary, fontSize: 13),
      filled: true,
      fillColor: colors.canvas,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.hero, width: 2),
      ),
    );
  }
}

class _SellerField extends StatelessWidget {
  const _SellerField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: c.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _FormError extends StatelessWidget {
  const _FormError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: TextStyle(color: c.textPrimary, fontSize: 12),
      ),
    );
  }
}

class _SellerItemThumbnail extends StatelessWidget {
  const _SellerItemThumbnail({required this.item});

  final MarketplaceItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(9),
      ),
      clipBehavior: Clip.antiAlias,
      child: item.imageUrl == null
          ? Icon(Icons.checkroom_outlined, color: c.textSecondary)
          : Image.network(
              item.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Icon(Icons.checkroom_outlined, color: c.textSecondary),
            ),
    );
  }
}

String _formatPrice(String value) {
  final amount = num.tryParse(value);
  if (amount == null) return value;
  final digits = amount.toInt().toString();
  final result = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) result.write('.');
    result.write(digits[index]);
  }
  return 'Rp $result';
}
