import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_repository.dart';

/// Auth state notifier for Riverpod
class AuthStateNotifier extends StateNotifier<AsyncValue<firebase_auth.User?>> {
  final AuthRepository _repository;

  AuthStateNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _repository.authStateChanges.listen((user) {
      state = AsyncValue.data(user);
    });
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.register(name: name, email: email, password: password);
      // Keep the user signed in. The router will route unverified email/password
      // users to the verification screen; once verified they go to dashboard.
      // (State also updates via authStateChanges.)
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      // Rethrow so the UI can show the real error instead of a fake success.
      rethrow;
    }
  }

  Future<void> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.setPersistence(remember: rememberMe);
      await _repository.login(email: email, password: password);
      // State will update via authStateChanges stream
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AsyncValue.data(null);
  }

  /// Sign in with Google. Rethrows so the UI can show a message.
  Future<void> loginWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      await _repository.signInWithGoogle();
      // State updates through authStateChanges.
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  /// Send a password reset email. Throws on failure so the UI can show it.
  Future<void> sendPasswordResetEmail(String email) {
    return _repository.sendPasswordResetEmail(email);
  }

  /// Resend the one-time email verification link.
  Future<void> sendEmailVerification() {
    return _repository.sendEmailVerification();
  }

  /// Reload user and return whether email is now verified.
  Future<bool> reloadEmailVerified() {
    return _repository.reloadEmailVerified();
  }
}

/// Provider for auth state
final authProvider = StateNotifierProvider<AuthStateNotifier, AsyncValue<firebase_auth.User?>>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthStateNotifier(repository);
});