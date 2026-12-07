import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/models/forum_post.dart';
import 'package:thriftio_mobile/features/forum/services/forum_service.dart';
import 'package:thriftio_mobile/features/forum/widgets/forum_network_image.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class ForumPostFormPage extends StatefulWidget {
  const ForumPostFormPage({
    super.key,
    required this.service,
    this.initialPost,
  });

  final ForumService service;
  final ForumPost? initialPost;

  bool get isEditing => initialPost != null;

  @override
  State<ForumPostFormPage> createState() => _ForumPostFormPageState();
}

class _ForumPostFormPageState extends State<ForumPostFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _imageCaptionController;

  late String _selectedCategory;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final post = widget.initialPost;
    _titleController = TextEditingController(text: post?.title ?? '');
    _contentController = TextEditingController(text: post?.content ?? '');
    _imageUrlController = TextEditingController(text: post?.imageUrl ?? '');
    _imageCaptionController = TextEditingController(
      text: post?.imageCaption ?? '',
    );

    final initialCode = post?.categoryCode ?? 'DISCUSSION';
    final validCodes = ForumCategoryFilter.editableCategories
        .map((e) => e.categoryCode!)
        .toSet();
    _selectedCategory = validCodes.contains(initialCode)
        ? initialCode
        : 'DISCUSSION';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _imageUrlController.dispose();
    _imageCaptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final input = ForumPostInput(
      title: _titleController.text,
      content: _contentController.text,
      category: _selectedCategory,
      imageUrl: _imageUrlController.text,
      imageCaption: _imageCaptionController.text,
    );

    try {
      final savedPost = widget.isEditing
          ? await widget.service.updatePost(widget.initialPost!.id, input)
          : await widget.service.createPost(input);

      if (!mounted) return;
      Navigator.of(context).pop(savedPost);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitError = e is ForumServiceException
            ? e.message
            : 'Gagal menyimpan thread forum.';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Thread' : 'Buat Thread',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: c.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (_submitError != null) ...[
              NeoCard(
                backgroundColor: c.surfaceAlt,
                shadowOffset: 0,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, color: c.accent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            NeoCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FieldLabel('Judul Thread'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _titleController,
                    maxLength: 200,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Contoh: Tips merawat jaket denim vintage',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Judul thread tidak boleh kosong.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Kategori'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cat in ForumCategoryFilter.editableCategories)
                        _CategoryOptionChip(
                          label: cat.label,
                          selected: _selectedCategory == cat.categoryCode,
                          onTap: () => setState(
                            () => _selectedCategory = cat.categoryCode!,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _FieldLabel('Isi Diskusi'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _contentController,
                    minLines: 4,
                    maxLines: 8,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Tulis pertanyaan, cerita thrifting, atau tips kamu...',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Isi diskusi tidak boleh kosong.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('URL Gambar (Opsional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _imageUrlController,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: _inputDecoration(
                      c,
                      hintText: 'https://contoh.com/foto-outfit.jpg',
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) return null;
                      if (!_isValidHttpUrl(trimmed)) {
                        return 'Masukkan URL gambar yang valid (http/https).';
                      }
                      return null;
                    },
                  ),
                  if (_isValidHttpUrl(_imageUrlController.text.trim())) ...[
                    const SizedBox(height: 10),
                    ForumNetworkImage(
                      imageUrl: _imageUrlController.text.trim(),
                      height: 160,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _FieldLabel('Caption Gambar (Opsional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _imageCaptionController,
                    maxLength: 200,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Keterangan singkat foto (opsional)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: NeoButton(
                      label: _isSubmitting
                          ? 'Menyimpan...'
                          : (widget.isEditing
                                ? 'Simpan Perubahan'
                                : 'Publikasikan Thread'),
                      icon: widget.isEditing
                          ? Icons.check_rounded
                          : Icons.send_rounded,
                      variant: NeoButtonVariant.primary,
                      onPressed: _isSubmitting ? null : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isValidHttpUrl(String value) {
    if (value.isEmpty) return false;
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  InputDecoration _inputDecoration(
    ThriftioColors c, {
    required String hintText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c.border, width: 1.5),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(fontSize: 13, color: c.textSecondary),
      filled: true,
      fillColor: c.canvas,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: c.hero, width: 2),
      ),
      errorBorder: border.copyWith(
        borderSide: BorderSide(color: c.accent, width: 1.5),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: c.accent, width: 2),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: c.textPrimary,
      ),
    );
  }
}

class _CategoryOptionChip extends StatelessWidget {
  const _CategoryOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.hero : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.border, width: 1.5),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: c.shadow,
                    offset: const Offset(2, 2),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? c.textOnHero : c.textPrimary,
          ),
        ),
      ),
    );
  }
}
