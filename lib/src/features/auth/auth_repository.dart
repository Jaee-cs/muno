import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:muno/src/core/utils/formatters.dart';
import 'category_seeder.dart';

/// Auth repository - handles Firebase Auth + Firestore user document
class AuthRepository {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CategorySeeder _categorySeeder = CategorySeeder();

  /// Stream of auth state changes
  Stream<firebase_auth.User?> get authStateChanges => _auth.authStateChanges();

  /// Current user
  firebase_auth.User? get currentUser => _auth.currentUser;

  /// Emails are unique identities: always trim and lowercase them.
  static String normalizeEmail(String email) => email.trim().toLowerCase();

  /// Register new user with email/password
  /// Returns the created user on success
  Future<firebase_auth.User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    // Validate before calling Firebase
    if (name.trim().length < AppConstants.minNameLength) {
      throw AuthException('Nama minimal ${AppConstants.minNameLength} karakter');
    }
    if (!email.contains('@') || !email.contains('.')) {
      throw AuthException('Email tidak valid');
    }
    if (password.length < AppConstants.minPasswordLength) {
      throw AuthException('Password minimal ${AppConstants.minPasswordLength} karakter');
    }

    final normalizedEmail = normalizeEmail(email);
    try {
      // Create user in Firebase Auth (backend enforces one account per email).
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('Gagal membuat akun. Coba lagi.');
      }

      // Only after Firebase confirmed the account: create the profile document.
      // Best effort - repaired by _ensureUserData on the next login.
      try {
        await _firestore.collection(AppConstants.usersCollection).doc(user.uid).set({
          'name': name.trim(),
          'email': normalizedEmail,
          'currency': 'IDR',
          'language': 'id',
          'themeMode': 'light',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Seed default categories (idempotent)
        await _categorySeeder.seedDefaultCategories(user.uid);
      } catch (e) {
        debugPrint('Profile bootstrap after register failed: $e');
      }

      // Send a one-time email verification link. The user stays signed in so
      // the app can take them straight to the dashboard after verification.
      try {
        await user.sendEmailVerification();
      } on firebase_auth.FirebaseAuthException catch (e) {
        // Account was created; surface a clear error so the UI can offer resend.
        throw _mapFirebaseAuthError(e);
      }

      return user;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Login with email/password
  Future<firebase_auth.User> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw AuthException('Email dan password wajib diisi');
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: normalizeEmail(email),
        password: password,
      );
      final user = credential.user!;
      // Make sure the Firestore profile document + default categories exist.
      // This also repairs accounts whose initial writes were rejected (for
      // example while the security rules had not been deployed yet).
      await _ensureUserData(user);
      return user;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Ensure the user's Firestore document and default categories exist.
  /// Idempotent, safe to call on every login. Never blocks login on failure.
  Future<void> _ensureUserData(firebase_auth.User user) async {
    try {
      final docRef =
          _firestore.collection(AppConstants.usersCollection).doc(user.uid);
      final doc = await docRef.get();
      if (!doc.exists) {
        final displayName = user.displayName?.trim();
        final fallbackName = (displayName != null && displayName.isNotEmpty)
            ? displayName
            : (user.email?.split('@').first ?? 'Pengguna');
        await docRef.set({
          'name': fallbackName,
          'email': user.email ?? '',
          'currency': 'IDR',
          'language': 'id',
          'themeMode': 'light',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (user.email != null && doc.data()?['email'] != user.email) {
        // Keep the profile document in sync after a verified email change.
        await docRef.set({
          'email': user.email,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await _categorySeeder.seedIfNeeded(user.uid);
    } catch (_) {
      // Ignore bootstrap failures; the app retries on the next login.
    }
  }

  /// Configure auth persistence ("Remember me").
  ///
  /// Only meaningful on web: LOCAL keeps the session after the browser closes,
  /// SESSION clears it. On mobile the platform manages persistence itself.
  Future<void> setPersistence({required bool remember}) async {
    if (!kIsWeb) return;
    try {
      await _auth.setPersistence(
        remember ? firebase_auth.Persistence.LOCAL : firebase_auth.Persistence.SESSION,
      );
    } catch (_) {
      // Ignore: persistence is best-effort.
    }
  }

  /// Send (or resend) a one-time verification link to the signed-in user.
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Pengguna belum masuk');
    if (user.emailVerified) return;
    try {
      await user.sendEmailVerification();
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Reload the current user and return whether the email is verified.
  Future<bool> reloadEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final refreshed = _auth.currentUser;
    return refreshed?.emailVerified ?? false;
  }

  /// Send a password reset email.
  ///
  /// Note: Firebase intentionally resolves the same way for registered and
  /// unregistered addresses, so callers cannot probe which emails exist.
  Future<void> sendPasswordResetEmail(String email) async {
    if (email.trim().isEmpty || !email.contains('@') || !email.contains('.')) {
      throw AuthException('Email tidak valid');
    }
    try {
      await _auth.sendPasswordResetEmail(email: normalizeEmail(email));
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Whether the signed-in account has an email/password provider.
  bool get hasPasswordProvider =>
      _auth.currentUser?.providerData.any((p) => p.providerId == 'password') ?? false;

  /// Current email of the signed-in user.
  String? get currentEmail => _auth.currentUser?.email;

  /// Ask Firebase to change the email after the user verifies the new address.
  /// The email is NOT updated until the verification link is opened.
  Future<void> requestEmailChange(String newEmail) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Pengguna belum masuk');
    final email = normalizeEmail(newEmail);
    if (!email.contains('@') || !email.contains('.')) {
      throw const AuthException('Format email tidak valid');
    }
    try {
      await user.verifyBeforeUpdateEmail(email);
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Re-authenticate with the current password (required by Firebase before
  /// sensitive operations like changing password or email).
  Future<void> reauthenticateWithPassword(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) throw const AuthException('Pengguna belum masuk');
    if (password.isEmpty) throw const AuthException('Password wajib diisi');
    final credential = firebase_auth.EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    try {
      await user.reauthenticateWithCredential(credential);
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Change password: re-authenticate first, then update on the backend.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < AppConstants.minPasswordLength) {
      throw AuthException('Password minimal ${AppConstants.minPasswordLength} karakter');
    }
    await reauthenticateWithPassword(currentPassword);
    try {
      await _auth.currentUser!.updatePassword(newPassword);
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Keep the Firebase Auth display name in sync with the profile name.
  Future<void> updateDisplayName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name);
    } catch (_) {
      // Best effort; Firestore remains the source of truth.
    }
  }

  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId:
          AppConstants.googleServerClientId.isEmpty ? null : AppConstants.googleServerClientId,
    );
    _googleInitialized = true;
  }

  /// Sign in with Google.
  ///
  /// On web this uses the Firebase popup flow (no client ID required in code);
  /// on mobile it uses the native Google Sign-In plugin, which needs the OAuth
  /// *Web client ID* in [AppConstants.googleServerClientId].
  Future<firebase_auth.User> signInWithGoogle() async {
    try {
      final firebase_auth.UserCredential credential;
      if (kIsWeb) {
        credential = await _auth.signInWithPopup(firebase_auth.GoogleAuthProvider());
      } else {
        await _ensureGoogleInitialized();
        final GoogleSignInAccount account = await GoogleSignIn.instance.authenticate();
        final String? idToken = account.authentication.idToken;
        if (idToken == null) {
          throw const AuthException('Gagal mendapatkan token dari Google');
        }
        credential = await _auth.signInWithCredential(
          firebase_auth.GoogleAuthProvider.credential(idToken: idToken),
        );
      }
      final user = credential.user!;
      await _ensureUserData(user);
      return user;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthException('Masuk dengan Google dibatalkan', cancelled: true);
      }
      throw AuthException('Gagal masuk dengan Google: ${e.description ?? e.code}');
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') {
        throw const AuthException('Masuk dengan Google dibatalkan', cancelled: true);
      }
      throw _mapFirebaseAuthError(e);
    }
  }

  /// Logout
  Future<void> logout() async {
    await _auth.signOut();
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Ignore: the user may not have been signed in with Google.
      }
    }
  }

  /// Map Firebase Auth errors to Indonesian messages
  AuthException _mapFirebaseAuthError(firebase_auth.FirebaseAuthException e) {
    switch (e.code) {
      // One email = one account, across every sign-in method (Google included).
      case 'email-already-in-use':
      case 'account-exists-with-different-credential':
      case 'credential-already-in-use':
        return const AuthException(
          'Email telah terdaftar. Silakan masuk menggunakan akun yang sudah ada.',
          emailInUse: true,
        );
      case 'invalid-email':
        return AuthException('Format email tidak valid');
      case 'weak-password':
        return AuthException('Password terlalu lemah (minimal ${AppConstants.minPasswordLength} karakter)');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthException('Email atau password salah');
      case 'too-many-requests':
        return AuthException('Terlalu banyak percobaan. Coba lagi nanti');
      case 'network-request-failed':
        return AuthException('Koneksi bermasalah. Periksa internet dan coba lagi');
      case 'requires-recent-login':
        return AuthException('Sesi kedaluwarsa. Silakan masuk ulang lalu coba lagi');
      case 'provider-already-linked':
        return AuthException('Email sudah terhubung ke akun lain');
      default:
        return AuthException('Terjadi kesalahan: ${e.message ?? e.code}');
    }
  }
}

/// Auth exception with Indonesian message
class AuthException implements Exception {
  final String message;
  final bool cancelled;

  /// True when the email is already attached to another account (any method).
  final bool emailInUse;
  const AuthException(this.message, {this.cancelled = false, this.emailInUse = false});

  @override
  String toString() => message;
}

/// Provider for AuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});