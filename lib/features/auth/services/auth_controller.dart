import 'package:flutter/material.dart';
import 'package:thriftio_mobile/features/auth/models/auth_user.dart';
import 'package:thriftio_mobile/features/auth/services/auth_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthService? service})
      : _service = service ?? AuthService();

  final AuthService _service;

  AuthSession? _session;
  bool _isGuest = false;

  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  String? get token => _session?.token;
  bool get isAuthenticated => _session != null;
  bool get isGuest => _isGuest && _session == null;

  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final session = await _service.login(
      username: username,
      password: password,
    );
    _session = session;
    _isGuest = false;
    notifyListeners();
    return session;
  }

  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
  }) async {
    final session = await _service.register(
      username: username,
      email: email,
      password: password,
      passwordConfirm: passwordConfirm,
    );
    _session = session;
    _isGuest = false;
    notifyListeners();
    return session;
  }

  void enterGuestMode() {
    _session = null;
    _isGuest = true;
    notifyListeners();
  }

  Future<void> logout() async {
    final currentToken = _session?.token;
    _session = null;
    _isGuest = false;
    notifyListeners();
    if (currentToken != null && currentToken.isNotEmpty) {
      await _service.logout(currentToken);
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}

class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  static AuthController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope tidak ditemukan di widget tree.');
    return scope!.notifier!;
  }

  static AuthController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;
  }
}
