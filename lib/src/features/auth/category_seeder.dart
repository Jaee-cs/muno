import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/utils/formatters.dart';

/// Category seeder - creates default categories for new users
class CategorySeeder {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Seed default categories for a user.
  ///
  /// Idempotent: [skipKeys] (entries formatted as `name|type`) lets callers add
  /// only the defaults that are missing, so new defaults can be delivered to
  /// existing accounts without duplicating or deleting anything.
  Future<void> seedDefaultCategories(String uid, {Set<String>? skipKeys}) async {
    final batch = _firestore.batch();
    final categoriesRef = _firestore.collection(AppConstants.categoriesCollection);
    
    final now = FieldValue.serverTimestamp();
    int index = 0;
    int writes = 0;

    // Income categories
    final incomeCategories = [
      {'name': 'Gaji', 'icon': 'salary'},
      {'name': 'Bonus', 'icon': 'bonus'},
      {'name': 'Hadiah', 'icon': 'gift'},
      {'name': 'Lainnya (Income)', 'icon': 'other'},
    ];

    // Expense categories
    final expenseCategories = [
      {'name': 'Makan & Minum', 'icon': 'food'},
      {'name': 'Transportasi', 'icon': 'transport'},
      {'name': 'Belanja', 'icon': 'shopping'},
      {'name': 'Tagihan', 'icon': 'bill'},
      {'name': 'Hiburan', 'icon': 'fun'},
      {'name': 'Kesehatan', 'icon': 'health'},
      {'name': 'Pendidikan', 'icon': 'edu'},
      // Money sent to other people (family/friends): a normal expense.
      {'name': 'Transfer', 'icon': 'transfer'},
      {'name': 'Lainnya (Expense)', 'icon': 'other'},
    ];

    // Add income categories
    for (final cat in incomeCategories) {
      if (skipKeys != null && skipKeys.contains('${cat['name']}|income')) continue;
      final docRef = categoriesRef.doc();
      batch.set(docRef, {
        'userId': uid,
        'name': cat['name'],
        'type': 'income',
        'icon': cat['icon'],
        'isActive': true,
        'isDefault': true,
        'createdAt': now,
        'sortOrder': index++,
      });
      writes++;
    }

    // Add expense categories
    for (final cat in expenseCategories) {
      if (skipKeys != null && skipKeys.contains('${cat['name']}|expense')) continue;
      final docRef = categoriesRef.doc();
      batch.set(docRef, {
        'userId': uid,
        'name': cat['name'],
        'type': 'expense',
        'icon': cat['icon'],
        'isActive': true,
        'isDefault': true,
        'createdAt': now,
        'sortOrder': index++,
      });
      writes++;
    }

    if (writes == 0) return;
    await batch.commit();
  }

  /// Check if user already has default categories seeded
  Future<bool> hasDefaultCategories(String uid) async {
    final snapshot = await _firestore
        .collection(AppConstants.categoriesCollection)
        .where('userId', isEqualTo: uid)
        .where('isDefault', isEqualTo: true)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  /// Ensure every default category exists (safe to call multiple times).
  ///
  /// Existing defaults are skipped by name+type; missing ones (e.g. a newly
  /// added default like "Transfer") are created additively.
  Future<void> seedIfNeeded(String uid) async {
    final existing = await _firestore
        .collection(AppConstants.categoriesCollection)
        .where('userId', isEqualTo: uid)
        .where('isDefault', isEqualTo: true)
        .get();
    final existingKeys = existing.docs
        .map((d) => '${(d.data()['name'] as String?)?.trim()}|${d.data()['type']}')
        .toSet();
    await seedDefaultCategories(uid, skipKeys: existingKeys);
  }
}

/// Provider for CategorySeeder
final categorySeederProvider = Provider<CategorySeeder>((ref) {
  return CategorySeeder();
});