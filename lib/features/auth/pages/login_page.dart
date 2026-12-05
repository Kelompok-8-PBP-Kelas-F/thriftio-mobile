import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';
import 'package:thriftio_mobile/features/auth/widgets/auth_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    final localErrors = <String, String>{};
    if (username.isEmpty) {
      localErrors['username'] = 'Username tidak boleh kosong.';
    }
    if (password.isEmpty) {
      localErrors['password'] = 'Kata sandi tidak boleh kosong.';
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
      await AuthScope.of(context).login(username: username, password: password);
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

  void _showForgotPasswordInfo() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Hubungi admin Thrift.io atau gunakan akun terdaftar untuk masuk.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthTopBar(),
              const SizedBox(height: 20),
              Text(
                'Masuk ke Thrift.io',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 34 / 28,
                  letterSpacing: -0.5,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Lanjutkan pencarian barang preloved favorit, wishlist, dan diskusi komunitasmu.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  height: 21 / 14,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              NeoCard(
                borderRadius: 16,
                shadowOffset: 3,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null) ...[
                      AuthErrorBanner(message: _errorMessage!),
                      const SizedBox(height: 16),
                    ],
                    NeoTextField(
                      label: 'Username',
                      controller: _usernameController,
                      hintText: 'contoh: farrel_thrift',
                      textInputAction: TextInputAction.next,
                      errorText: _fieldErrors['username'],
                    ),
                    const SizedBox(height: 16),
                    NeoTextField(
                      label: 'Kata Sandi',
                      controller: _passwordController,
                      hintText: '••••••••••••',
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      errorText: _fieldErrors['password'],
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => authButtonTap(_showForgotPasswordInfo),
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        foregroundColor: c.accent,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Lupa kata sandi?'),
                    ),
                    const SizedBox(height: 16),
                    AuthSubmitButton(
                      label: 'Masuk',
                      variant: NeoButtonVariant.primary,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Belum punya akun?',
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
                              .pushReplacementNamed(AppRoutes.register),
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
                    child: const Text('Daftar di sini'),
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
