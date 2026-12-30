import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.verified,
  });
  final String id;
  final String email;
  final bool verified;
}

/// [code] follows Firebase Auth error codes.
class AuthFailure implements Exception {
  const AuthFailure(this.code);
  final String code;
}

abstract interface class AuthRepository {
  AppUser? get currentUser;
  Stream<AppUser?> changes();
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> sendVerification();
  Future<bool> refreshVerification();
  Future<void> signOut();
}

abstract interface class ProfileRepository {
  Future<void> ensure(AppUser user);
  Future<String> displayName(String userId);
  Future<void> setDisplayName(String userId, String name);
}

final authProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError(),
);
final profileProvider = Provider<ProfileRepository>(
  (ref) => throw UnimplementedError(),
);
