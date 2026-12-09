import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/profile/models/user_profile.dart';
import 'package:thriftio_mobile/features/profile/services/profile_service.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.initialProfile,
    required this.token,
    required this.service,
  });

  final UserProfile initialProfile;
  final String token;
  final ProfileService service;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _bioController;
  late final TextEditingController _locationController;
  late final TextEditingController _phoneController;
  late final TextEditingController _lineIdController;

  Uint8List? _pickedAvatarBytes;
  String? _pickedAvatarName;
  bool _removeAvatar = false;
  bool _isSaving = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _firstNameController = TextEditingController(text: p.firstName);
    _lastNameController = TextEditingController(text: p.lastName);
    _bioController = TextEditingController(text: p.bio);
    _locationController = TextEditingController(text: p.location);
    _phoneController = TextEditingController(text: p.phone);
    _lineIdController = TextEditingController(text: p.lineId);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    _lineIdController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final selection = await FilePicker.pickFiles(type: FileType.image);
      if (!mounted || selection.isEmpty) return;
      final file = selection.first;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membaca file gambar.')),
        );
        return;
      }
      setState(() {
        _pickedAvatarBytes = bytes;
        _pickedAvatarName = file.name.isNotEmpty ? file.name : 'avatar.jpg';
        _removeAvatar = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat memilih gambar.')),
      );
    }
  }

  void _clearAvatar() {
    setState(() {
      _pickedAvatarBytes = null;
      _pickedAvatarName = null;
      _removeAvatar = true;
    });
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? true)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _fieldErrors = const {};
    });

    try {
      final updated = await widget.service.updateMyProfile(
        token: widget.token,
        draft: UserProfileDraft(
          firstName: _firstNameController.text,
          lastName: _lastNameController.text,
          bio: _bioController.text,
          location: _locationController.text,
          phone: _phoneController.text,
          lineId: _lineIdController.text,
          avatarBytes: _pickedAvatarBytes,
          avatarName: _pickedAvatarName,
          removeAvatar: _removeAvatar,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on ProfileApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _fieldErrors = error.fieldErrors;
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final errorColor = Theme.of(context).colorScheme.error;
    final hasExistingAvatar =
        !_removeAvatar &&
        widget.initialProfile.avatarUrl != null &&
        widget.initialProfile.avatarUrl!.isNotEmpty;
    final hasAnyAvatar = _pickedAvatarBytes != null || hasExistingAvatar;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Text(
                'AKUN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Edit Profil',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: errorColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: errorColor, width: 1.5),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: errorColor,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              NeoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FOTO PROFIL',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _AvatarPreview(
                          initial: widget.initialProfile.initial,
                          pickedBytes: _pickedAvatarBytes,
                          avatarUrl: hasExistingAvatar
                              ? widget.initialProfile.avatarUrl
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              NeoButton(
                                label: 'Pilih Foto',
                                icon: Icons.photo_library_outlined,
                                variant: NeoButtonVariant.mustard,
                                compact: true,
                                onPressed: _isSaving ? null : _pickAvatar,
                              ),
                              if (hasAnyAvatar)
                                NeoButton(
                                  label: 'Hapus Foto',
                                  icon: Icons.delete_outline_rounded,
                                  variant: NeoButtonVariant.outline,
                                  compact: true,
                                  onPressed: _isSaving ? null : _clearAvatar,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_fieldErrors['avatar'] != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _fieldErrors['avatar']!,
                        style: TextStyle(fontSize: 12, color: errorColor),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _ProfileInputField(
                label: 'NAMA DEPAN',
                controller: _firstNameController,
                hintText: 'Masukkan nama depan',
                errorText: _fieldErrors['first_name'],
                maxLength: 150,
              ),
              const SizedBox(height: 12),
              _ProfileInputField(
                label: 'NAMA BELAKANG',
                controller: _lastNameController,
                hintText: 'Masukkan nama belakang',
                errorText: _fieldErrors['last_name'],
                maxLength: 150,
              ),
              const SizedBox(height: 12),
              _ProfileInputField(
                label: 'BIO',
                controller: _bioController,
                hintText: 'Ceritakan tentang diri atau toko thrift kamu',
                errorText: _fieldErrors['bio'],
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              _ProfileInputField(
                label: 'LOKASI',
                controller: _locationController,
                hintText: 'Contoh: Depok, Jawa Barat',
                errorText: _fieldErrors['location'],
                maxLength: 100,
              ),
              const SizedBox(height: 12),
              _ProfileInputField(
                label: 'NOMOR TELEPON',
                controller: _phoneController,
                hintText: 'Contoh: 081234567890',
                errorText: _fieldErrors['phone'],
                keyboardType: TextInputType.phone,
                maxLength: 20,
              ),
              const SizedBox(height: 12),
              _ProfileInputField(
                label: 'LINE ID',
                controller: _lineIdController,
                hintText: 'Contoh: @thrift_id',
                errorText: _fieldErrors['line_id'],
                maxLength: 50,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: NeoButton(
                      label: _isSaving ? 'Menyimpan...' : 'Simpan',
                      variant: NeoButtonVariant.primary,
                      onPressed: _isSaving ? null : _submit,
                    ),
                  ),
                  const SizedBox(width: 12),
                  NeoButton(
                    label: 'Batal',
                    variant: NeoButtonVariant.outline,
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({
    required this.initial,
    this.pickedBytes,
    this.avatarUrl,
  });

  final String initial;
  final Uint8List? pickedBytes;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    Widget content;
    if (pickedBytes != null) {
      content = Image.memory(pickedBytes!, fit: BoxFit.cover);
    } else if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      content = Image.network(
        avatarUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
      );
    } else {
      content = Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      );
    }

    return Container(
      width: 72,
      height: 72,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.mustard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 1.5),
      ),
      child: content,
    );
  }
}

class _ProfileInputField extends StatelessWidget {
  const _ProfileInputField({
    required this.label,
    required this.controller,
    this.hintText,
    this.errorText,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? errorText;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final errorColor = Theme.of(context).colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? errorColor : c.border,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: c.shadow,
                offset: const Offset(3, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            maxLines: maxLines,
            maxLength: maxLength,
            keyboardType: keyboardType,
            style: TextStyle(fontSize: 14, color: c.textPrimary),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(color: c.textSecondary, fontSize: 13.5),
              counterText: '',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: errorColor,
            ),
          ),
        ],
      ],
    );
  }
}
