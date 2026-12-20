import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/utils/formatters.dart';

/// Category model
class Category {
  final String id;
  final String userId;
  final String name;
  final String type; // income, expense
  final String icon;
  final bool isActive;
  final bool isDefault;
  final DateTime? createdAt;

  const Category({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.icon,
    required this.isActive,
    required this.isDefault,
    this.createdAt,
  });

  factory Category.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Category(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      type: data['type'] ?? 'expense',
      icon: data['icon'] ?? 'category',
      isActive: data['isActive'] ?? true,
      isDefault: data['isDefault'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'type': type,
      'icon': icon,
      'isActive': isActive,
      'isDefault': isDefault,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Category copyWith({
    String? name,
    String? type,
    String? icon,
    bool? isActive,
  }) {
    return Category(
      id: id,
      userId: userId,
      name: name ?? this.name,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault,
      createdAt: createdAt,
    );
  }
}

/// Category repository
class CategoryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream of all categories for a user (including inactive)
  Stream<List<Category>> getCategoriesStream(String uid) {
    return _firestore
        .collection(AppConstants.categoriesCollection)
        .where('userId', isEqualTo: uid)
        .orderBy('type')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Category.fromFirestore).toList());
  }

  /// Stream of active income categories (for transaction forms)
  Stream<List<Category>> getActiveIncomeCategoriesStream(String uid) {
    return _firestore
        .collection(AppConstants.categoriesCollection)
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: 'income')
        .where('isActive', isEqualTo: true)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Category.fromFirestore).toList());
  }

  /// Stream of active expense categories (for transaction forms)
  Stream<List<Category>> getActiveExpenseCategoriesStream(String uid) {
    return _firestore
        .collection(AppConstants.categoriesCollection)
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: 'expense')
        .where('isActive', isEqualTo: true)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Category.fromFirestore).toList());
  }

  /// Get category by ID
  Future<Category?> getCategory(String uid, String categoryId) async {
    final doc = await _firestore
        .collection(AppConstants.categoriesCollection)
        .doc(categoryId)
        .get();
    if (!doc.exists || doc.data()!['userId'] != uid) return null;
    return Category.fromFirestore(doc);
  }

  /// Add new category
  Future<Category> addCategory({
    required String uid,
    required String name,
    required String type,
    required String icon,
  }) async {
    // Validate
    if (name.trim().length < AppConstants.minNameLength) {
      throw CategoryException('Nama minimal ${AppConstants.minNameLength} karakter');
    }
    if (!AppConstants.categoryTypes.contains(type)) {
      throw CategoryException('Tipe kategori tidak valid (income/expense)');
    }

    // Check unique name per type per user (case-insensitive)
    final existing = await _firestore
        .collection(AppConstants.categoriesCollection)
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: type)
        .where('name', isEqualTo: name.trim())
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      throw CategoryException('Nama sudah dipakai');
    }

    final docRef = await _firestore.collection(AppConstants.categoriesCollection).add({
      'userId': uid,
      'name': name.trim(),
      'type': type,
      'icon': icon,
      'isActive': true,
      'isDefault': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    final doc = await docRef.get();
    return Category.fromFirestore(doc);
  }

  /// Update category
  Future<void> updateCategory({
    required String uid,
    required String categoryId,
    String? name,
    String? type,
    String? icon,
    bool? isActive,
  }) async {
    final category = await getCategory(uid, categoryId);
    if (category == null) throw CategoryException('Kategori tidak ditemukan');

    final updates = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};

    if (name != null && name.trim() != category.name) {
      if (name.trim().length < AppConstants.minNameLength) {
        throw CategoryException('Nama minimal ${AppConstants.minNameLength} karakter');
      }
      // Check unique name per type (case-insensitive)
      final checkType = type ?? category.type;
      final existing = await _firestore
          .collection(AppConstants.categoriesCollection)
          .where('userId', isEqualTo: uid)
          .where('type', isEqualTo: checkType)
          .where('name', isEqualTo: name.trim())
          .limit(1)
          .get();
      if (existing.docs.any((d) => d.id != categoryId)) {
        throw CategoryException('Nama sudah dipakai');
      }
      updates['name'] = name.trim();
    }

    if (type != null && type != category.type) {
      if (!AppConstants.categoryTypes.contains(type)) {
        throw CategoryException('Tipe kategori tidak valid');
      }
      updates['type'] = type;
    }

    if (icon != null && icon != category.icon) {
      updates['icon'] = icon;
    }

    if (isActive != null && isActive != category.isActive) {
      updates['isActive'] = isActive;
    }

    if (updates.length > 1) {
      await _firestore
          .collection(AppConstants.categoriesCollection)
          .doc(categoryId)
          .update(updates);
    }
  }

  /// Delete or hide category
  /// If category has transactions -> soft delete (isActive = false)
  /// If no transactions -> hard delete
  Future<void> deleteCategory(String uid, String categoryId) async {
    final category = await getCategory(uid, categoryId);
    if (category == null) throw CategoryException('Kategori tidak ditemukan');

    final hasTransactions = await _isCategoryUsedInTransactions(uid, categoryId);

    if (hasTransactions) {
      // Soft delete (hide)
      await _firestore
          .collection(AppConstants.categoriesCollection)
          .doc(categoryId)
          .update({'isActive': false, 'updatedAt': FieldValue.serverTimestamp()});
    } else {
      // Hard delete
      await _firestore.collection(AppConstants.categoriesCollection).doc(categoryId).delete();
    }
  }

  /// Check if category is referenced in any transaction
  Future<bool> _isCategoryUsedInTransactions(String uid, String categoryId) async {
    final snapshot = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('categoryId', isEqualTo: categoryId)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }
}

/// Category exception
class CategoryException implements Exception {
  final String message;
  const CategoryException(this.message);
  
  @override
  String toString() => message;
}

/// Provider for CategoryRepository
final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository();
});