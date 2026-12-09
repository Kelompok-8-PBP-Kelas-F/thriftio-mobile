import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class EventFormPage extends StatefulWidget {
  const EventFormPage({super.key, required this.service});

  final EventService service;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  static const _categories = ['Workshop', 'Thrift/Bazaar', 'Swap'];
  static const _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _rulesController = TextEditingController();
  final _preparationController = TextEditingController();
  final _locationController = TextEditingController();
  final _feeController = TextEditingController(text: '0');
  final _capacityController = TextEditingController();

  String _category = _categories.first;
  DateTime? _date;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  Uint8List? _coverImage;
  String? _coverImageName;
  bool _isPickingImage = false;
  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  String? _submitError;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _rulesController.dispose();
    _preparationController.dispose();
    _locationController.dispose();
    _feeController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (selected != null && mounted) setState(() => _date = selected);
  }

  Future<void> _selectTime({required bool isEndTime}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime:
          (isEndTime ? _endTime : _startTime) ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isEndTime) {
        _endTime = selected;
      } else {
        _startTime = selected;
      }
    });
  }

  Future<void> _pickCoverImage() async {
    setState(() {
      _isPickingImage = true;
      _submitError = null;
    });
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
        _coverImage = bytes;
        _coverImageName = file.name;
      });
    } on Exception {
      if (mounted) {
        setState(() => _submitError = 'Gagal memilih gambar cover.');
      }
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _hasSubmitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final date = _date;
    final startTime = _startTime;
    if (date == null || startTime == null) {
      return;
    }
    if (_endTime != null && _toMinutes(_endTime!) <= _toMinutes(startTime)) {
      setState(() => _submitError = 'Waktu selesai harus setelah waktu mulai.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final input = EventCreateInput(
      name: _nameController.text,
      category: _category,
      description: _descriptionController.text,
      rules: _rulesController.text,
      preparationNotes: _preparationController.text,
      date: date,
      time: _formatTime(startTime),
      endTime: _endTime == null ? null : _formatTime(_endTime!),
      location: _locationController.text,
      registrationFee: _feeController.text.trim().isEmpty
          ? '0'
          : _feeController.text.trim(),
      maxAttendees: _capacityController.text.trim().isEmpty
          ? null
          : _capacityController.text.trim(),
      coverImageBytes: _coverImage,
      coverImageName: _coverImageName,
    );

    try {
      final event = await widget.service.createEvent(input);
      if (!mounted) return;
      Navigator.of(context).pop(event);
    } on EventApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = error.message;
        _isSubmitting = false;
      });
    }
  }

  int _toMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  String _formatDate(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} '
      '${_months[date.month - 1]} ${date.year}';

  String _formatTimeLabel(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}.'
      '${time.minute.toString().padLeft(2, '0')}';

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  String? _validateFee(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final amount = num.tryParse(trimmed);
    if (amount == null || amount < 0) {
      return 'Masukkan biaya yang valid (minimal Rp 0).';
    }
    return null;
  }

  String? _validateCapacity(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final capacity = int.tryParse(trimmed);
    if (capacity == null || capacity < 1) {
      return 'Kuota harus berupa angka minimal 1.';
    }
    return null;
  }

  InputDecoration _inputDecoration(
    ThriftioColors c, {
    required String hintText,
    Widget? suffixIcon,
    String? errorText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c.border, width: 1.5),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(fontSize: 13, color: c.textSecondary),
      suffixIcon: suffixIcon,
      errorText: errorText,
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

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tambah Event',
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
                  _FieldLabel('Nama Event'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    maxLength: 200,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Contoh: Bazar Preloved Depok',
                    ),
                    validator: (value) => _validateRequired(value, 'Nama event'),
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Kategori'),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: _inputDecoration(c, hintText: 'Pilih kategori'),
                    items: [
                      for (final category in _categories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: _isSubmitting
                        ? null
                        : (value) {
                            if (value != null) setState(() => _category = value);
                          },
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Deskripsi Event'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _descriptionController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Jelaskan acara yang akan diselenggarakan.',
                    ),
                    validator: (value) =>
                        _validateRequired(value, 'Deskripsi event'),
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Aturan Acara (Opsional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _rulesController,
                    minLines: 2,
                    maxLines: 5,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Tulis satu aturan dalam setiap baris.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Catatan Persiapan (Opsional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _preparationController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Contoh: bawa tas belanja sendiri.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Tanggal Event'),
                  const SizedBox(height: 6),
                  InkWell(
                    key: const ValueKey('event-date-field'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: _isSubmitting ? null : _selectDate,
                    child: InputDecorator(
                      decoration: _inputDecoration(
                        c,
                        hintText: 'Pilih tanggal event',
                        suffixIcon: const Icon(
                          Icons.calendar_today_outlined,
                        ),
                        errorText: _hasSubmitted && _date == null
                            ? 'Tanggal event wajib dipilih.'
                            : null,
                      ),
                      child: Text(
                        _date == null
                            ? 'Pilih tanggal event'
                            : _formatDate(_date!),
                        style: TextStyle(
                          color: _date == null ? c.textSecondary : c.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Waktu Event'),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _TimePickerField(
                          label: 'Mulai',
                          value: _startTime == null
                              ? null
                              : _formatTimeLabel(_startTime!),
                          onTap: _isSubmitting
                              ? null
                              : () => _selectTime(isEndTime: false),
                          c: c,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TimePickerField(
                          label: 'Selesai (Opsional)',
                          value: _endTime == null
                              ? null
                              : _formatTimeLabel(_endTime!),
                          onTap: _isSubmitting
                              ? null
                              : () => _selectTime(isEndTime: true),
                          onClear: _endTime == null || _isSubmitting
                              ? null
                              : () => setState(() => _endTime = null),
                          c: c,
                        ),
                      ),
                    ],
                  ),
                  if (_startTime == null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Waktu mulai wajib dipilih.',
                      style: TextStyle(
                        color: _hasSubmitted ? c.accent : c.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _FieldLabel('Lokasi'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _locationController,
                    maxLength: 200,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Contoh: Gedung Sate, Bandung',
                      suffixIcon: const Icon(Icons.location_on_outlined),
                    ),
                    validator: (value) => _validateRequired(value, 'Lokasi'),
                  ),
                  Text(
                    'Koordinat lokasi akan dicari otomatis melalui OpenStreetMap.',
                    style: TextStyle(color: c.textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Biaya Pendaftaran (Rp)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _feeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      c,
                      hintText: '0 untuk event gratis',
                      suffixIcon: const Icon(Icons.payments_outlined),
                    ),
                    validator: _validateFee,
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Kuota Peserta (Opsional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _capacityController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      c,
                      hintText: 'Kosongkan jika tanpa batas',
                      suffixIcon: const Icon(Icons.groups_outlined),
                    ),
                    validator: _validateCapacity,
                  ),
                  const SizedBox(height: 14),
                  _FieldLabel('Gambar Cover (Opsional)'),
                  const SizedBox(height: 6),
                  if (_coverImage == null)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isPickingImage || _isSubmitting
                            ? null
                            : _pickCoverImage,
                        icon: _isPickingImage
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          _isPickingImage ? 'Memilih gambar...' : 'Pilih Gambar',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.textPrimary,
                          side: BorderSide(color: c.border, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    )
                  else
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            _coverImage!,
                            width: double.infinity,
                            height: 180,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: IconButton.filled(
                            tooltip: 'Hapus gambar cover',
                            onPressed: _isSubmitting
                                ? null
                                : () => setState(() {
                                    _coverImage = null;
                                    _coverImageName = null;
                                  }),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                      ],
                    ),
                  if (_coverImageName != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _coverImageName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.textSecondary, fontSize: 11),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: NeoButton(
                      label: _isSubmitting ? 'Menyimpan...' : 'Publikasikan Event',
                      icon: Icons.event_available_rounded,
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

class _TimePickerField extends StatelessWidget {
  const _TimePickerField({
    required this.label,
    required this.value,
    required this.onTap,
    required this.c,
    this.onClear,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final ThriftioColors c;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c.border, width: 1.5),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: c.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: InputDecorator(
            decoration: InputDecoration(
              filled: true,
              fillColor: c.canvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
              suffixIcon: value == null
                  ? const Icon(Icons.access_time_rounded)
                  : onClear == null
                  ? const Icon(Icons.access_time_rounded)
                  : IconButton(
                      tooltip: 'Hapus waktu selesai',
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
              border: border,
              enabledBorder: border,
            ),
            child: Text(
              value ?? 'Pilih waktu',
              style: TextStyle(
                fontSize: 13,
                color: value == null ? c.textSecondary : c.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
