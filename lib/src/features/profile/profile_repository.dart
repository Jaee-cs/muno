import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:muno/src/core/utils/formatters.dart';

/// User profile model
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String currency;
  final String language;
  final String themeMode;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.currency,
    required this.language,
    required this.themeMode,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserProfile(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      currency: data['currency'] ?? 'IDR',
      language: data['language'] ?? 'id',
      themeMode: data['themeMode'] ?? 'light',
      photoUrl: (data['photoUrl'] as String?)?.trim().isEmpty == true ? null : data['photoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'currency': currency,
      'language': language,
      'themeMode': themeMode,
      'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? currency,
    String? language,
    String? themeMode,
    String? photoUrl,
    bool clearPhotoUrl = false,
  }) {
    return UserProfile(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      currency: currency ?? this.currency,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Profile repository - handles user profile in Firestore
class ProfileRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const int maxPhotoBytes = 2 * 1024 * 1024; // 2 MB
  static const Set<String> allowedPhotoExtensions = {'jpg', 'jpeg', 'png'};

  // Cloudinary (unsigned upload) - no API secret stored in client.
  static const String _cloudinaryCloudName = 'li0pbygb';
  static const String _cloudinaryUploadPreset = 'munoprofile';
  static const String _cloudinaryFolder = 'muno/avatars';

  /// Get user profile stream
  Stream<UserProfile?> getProfileStream(String uid) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserProfile.fromFirestore(doc) : null);
  }

  /// Get user profile once
  Future<UserProfile?> getProfile(String uid) async {
    final doc = await _firestore.collection(AppConstants.usersCollection).doc(uid).get();
    return doc.exists ? UserProfile.fromFirestore(doc) : null;
  }

  /// Update user name
  Future<void> updateName(String uid, String name) async {
    if (name.trim().length < AppConstants.minNameLength) {
      throw ProfileException('Nama minimal ${AppConstants.minNameLength} karakter');
    }
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update({'name': name.trim(), 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Update language preference
  Future<void> updateLanguage(String uid, String languageCode) async {
    if (!['id', 'en'].contains(languageCode)) {
      throw ProfileException('Bahasa tidak didukung');
    }
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update({'language': languageCode, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Update theme mode preference
  Future<void> updateThemeMode(String uid, String themeMode) async {
    if (!['light', 'dark', 'system'].contains(themeMode)) {
      throw ProfileException('Mode tampilan tidak valid');
    }
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update({'themeMode': themeMode, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Upload/replace profile photo to Cloudinary and persist its URL on the user document.
  Future<String> uploadProfilePhoto({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    if (!allowedPhotoExtensions.contains(ext)) {
      throw const ProfileException('Format foto tidak didukung. Gunakan JPG, JPEG, atau PNG.');
    }
    if (bytes.isEmpty) {
      throw const ProfileException('File foto tidak valid.');
    }
    if (bytes.length > maxPhotoBytes) {
      throw const ProfileException('Ukuran foto maksimal 2 MB.');
    }

    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/image/upload');
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _cloudinaryUploadPreset
      ..fields['folder'] = _cloudinaryFolder
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'avatar_$uid.$ext'));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const ProfileException('Gagal mengunggah foto profil. Coba lagi.');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final url = (body['secure_url'] as String?) ?? (body['url'] as String?);
    if (url == null || url.isEmpty) {
      throw const ProfileException('Respons upload foto tidak valid.');
    }

    await _firestore.collection(AppConstants.usersCollection).doc(uid).set({
      'photoUrl': url,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return url;
  }

  /// Remove profile photo reference from the user document.
  /// Note: deleting the Cloudinary asset requires a signed API (secret), so we
  /// only clear the URL in Firestore (source of truth for the app).
  Future<void> deleteProfilePhoto(String uid) async {
    await _firestore.collection(AppConstants.usersCollection).doc(uid).set({
      'photoUrl': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

/// Profile exception
class ProfileException implements Exception {
  final String message;
  const ProfileException(this.message);
  
  @override
  String toString() => message;
}

/// Provider for ProfileRepository
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository();
});