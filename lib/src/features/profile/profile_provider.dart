import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/theme_provider.dart';
import 'profile_repository.dart';
import 'reset_data_repository.dart';

/// Profile state notifier
///
/// Also keeps the app-wide language ([localeProvider]) and theme
/// ([themeModeProvider]) in sync with the preferences stored on the user
/// document, so choosing a language / appearance takes effect immediately and
/// survives a reload (TASK-202).
class ProfileNotifier extends StateNotifier<AsyncValue<UserProfile?>> {
  final ProfileRepository _repository;
  final Ref _ref;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  ProfileNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getProfileStream(user.uid).listen(
          (profile) {
            state = AsyncValue.data(profile);
            _applyPreferences(profile);
          },
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data(null);
        _resetPreferences();
      }
    });
  }

  /// Push the stored language/theme into the app-wide providers.
  void _applyPreferences(UserProfile? profile) {
    if (profile == null) return;
    _ref.read(localeProvider.notifier).setLanguageCode(profile.language);
    _ref.read(themeModeProvider.notifier).setThemeModeFromStorage(profile.themeMode);
  }

  void _resetPreferences() {
    _ref.read(localeProvider.notifier).setLanguageCode('id');
    _ref.read(themeModeProvider.notifier).setThemeMode(AppThemeMode.light);
  }

  Future<void> updateName(String name) async {
    final user = _auth.currentUser;
    if (user == null) return;

    state = const AsyncValue.loading();
    try {
      await _repository.updateName(user.uid, name);
      // State will update via stream
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> updateLanguage(String languageCode) async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Apply immediately so the UI switches without waiting for the stream echo.
    _ref.read(localeProvider.notifier).setLanguageCode(languageCode);
    try {
      await _repository.updateLanguage(user.uid, languageCode);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> updateThemeMode(String themeMode) async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Apply immediately so the theme switches without waiting for the stream echo.
    _ref.read(themeModeProvider.notifier).setThemeModeFromStorage(themeMode);
    try {
      await _repository.updateThemeMode(user.uid, themeMode);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> uploadProfilePhoto({
    required Uint8List bytes,
    required String extension,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw const ProfileException('Pengguna belum masuk.');
    await _repository.uploadProfilePhoto(uid: user.uid, bytes: bytes, extension: extension);
    // Profile stream will emit the updated photoUrl.
  }

  Future<void> deleteProfilePhoto() async {
    final user = _auth.currentUser;
    if (user == null) throw const ProfileException('Pengguna belum masuk.');
    await _repository.deleteProfilePhoto(user.uid);
    // Profile stream will emit the cleared photoUrl.
  }

  /// Permanently deletes all financial data of the signed-in user.
  /// The account, profile, photo and preferences are kept.
  Future<void> resetFinancialData() async {
    final user = _auth.currentUser;
    if (user == null) throw const ProfileException('Pengguna belum masuk.');
    await _ref.read(resetDataRepositoryProvider).resetFinancialData(user.uid);
  }
}

/// Provider for profile state
final profileProvider = StateNotifierProvider<ProfileNotifier, AsyncValue<UserProfile?>>((ref) {
  final repository = ref.watch(profileRepositoryProvider);
  return ProfileNotifier(repository, ref);
});
