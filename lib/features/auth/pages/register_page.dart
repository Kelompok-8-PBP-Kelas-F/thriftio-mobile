import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
import 'package:thriftio_mobile/features/auth/widgets/auth_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final passwordConfirm = _passwordConfirmController.text;

    final localErrors = <String, String>{};
    if (username.isEmpty) {
      localErrors['username'] = 'Username tidak boleh kosong.';
    }
    if (email.isEmpty || !email.contains('@')) {
      localErrors['email'] = 'Masukkan alamat email yang valid.';
    }
    if (password.length < 8) {
      localErrors['password'] = 'Kata sandi minimal 8 karakter.';
    }
    if (passwordConfirm != password) {
      localErrors['password_confirm'] = 'Konfirmasi kata sandi tidak cocok.';
    }
    if (localErrors.isNotEmpty) {
      setState(() {
        _fieldErrors = localErrors;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _fieldErrors = const {};
    });

    try {
      await AuthScope.of(context).register(
        username: username,
        email: email,
        password: password,
        passwordConfirm: passwordConfirm,
      );
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    } on AuthApiException catch (exc) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exc.message;
        _fieldErrors = exc.fieldErrors;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthTopBar(),
              const SizedBox(height: 16),
              Text(
                'Buat Akun Baru',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 34 / 28,
                  letterSpacing: -0.5,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Gabung komunitas slow fashion untuk jual-beli preloved & ikut bazar.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  height: 18 / 12,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              NeoCard(
                borderRadius: 16,
                shadowOffset: 3,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null) ...[
                      AuthErrorBanner(message: _errorMessage!),
                      const SizedBox(height: 12),
                    ],
                    NeoTextField(
                      label: 'Username',
                      controller: _usernameController,
                      hintText: 'contoh: nabil_vintage',
                      textInputAction: TextInputAction.next,
                      errorText: _fieldErrors['username'],
                    ),
                    const SizedBox(height: 12),
                    NeoTextField(
                      label: 'Email',
                      controller: _emailController,
                      hintText: 'nabil@ui.ac.id',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      errorText: _fieldErrors['email'],
                    ),
                    const SizedBox(height: 12),
                    NeoTextField(
                      label: 'Kata Sandi',
                      controller: _passwordController,
                      hintText: 'Minimal 8 karakter',
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      errorText: _fieldErrors['password'],
                    ),
                    const SizedBox(height: 12),
                    NeoTextField(
                      label: 'Konfirmasi Kata Sandi',
                      controller: _passwordConfirmController,
                      hintText: 'Ulangi kata sandi',
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      errorText: _fieldErrors['password_confirm'],
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 12),
                    AuthSubmitButton(
                      label: 'Buat Akun Thrift.io',
                      variant: NeoButtonVariant.mustard,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Sudah punya akun?',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () => authButtonTap(
                      () =>
                          Navigator.of(context)
                              .pushReplacementNamed(AppRoutes.login),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: c.accent,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Masuk sekarang'),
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
