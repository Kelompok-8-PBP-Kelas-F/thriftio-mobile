class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    this.isSuperuser = false,
    this.isStaff = false,
  });

  final int id;
  final String username;
  final String email;
  final bool isSuperuser;
  final bool isStaff;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      isSuperuser: json['is_superuser'] == true,
      isStaff: json['is_staff'] == true,
    );
  }
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final AuthUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    if (rawUser is! Map) {
      throw const FormatException('Missing user payload');
    }
    return AuthSession(
      token: json['token']?.toString() ?? '',
      user: AuthUser.fromJson(Map<String, dynamic>.from(rawUser)),
    );
  }
}
