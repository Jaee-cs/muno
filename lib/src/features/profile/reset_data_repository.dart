import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/utils/formatters.dart';
import '../auth/category_seeder.dart';

/// Permanently deletes the signed-in user's financial data (transactions,
/// wallets, categories) while keeping the account, profile, photo and
/// preferences untouched.
///
/// Firestore is the backend here: every query is scoped by `userId` and the
/// deletions run in atomic [WriteBatch]es (Firestore's transaction primitive,
/// committed server-side), ordered so dependent documents go first.
class ResetDataRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CategorySeeder _categorySeeder = CategorySeeder();

  /// Firestore allows at most 500 writes per batch; keep a safe margin.
  static const int _batchSize = 400;

  Future<void> resetFinancialData(String uid) async {
    // Order matters: transactions reference wallets/categories.
    await _deleteUserDocs(AppConstants.transactionsCollection, uid);
    await _deleteUserDocs(AppConstants.walletsCollection, uid);
    await _deleteUserDocs(AppConstants.categoriesCollection, uid);

    // Back to the fresh-account state: default categories available again,
    // no wallets and no transactions.
    await _categorySeeder.seedDefaultCategories(uid);
  }

  Future<void> _deleteUserDocs(String collection, String uid) async {
    final snapshot = await _firestore
        .collection(collection)
        .where('userId', isEqualTo: uid)
        .get();

    final docs = snapshot.docs;
    for (var start = 0; start < docs.length; start += _batchSize) {
      final batch = _firestore.batch();
      final end = (start + _batchSize).clamp(0, docs.length);
      for (final doc in docs.sublist(start, end)) {
        // Guard against ever touching another user's document.
        if (doc.data()['userId'] != uid) continue;
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}

final resetDataRepositoryProvider = Provider<ResetDataRepository>((ref) {
  return ResetDataRepository();
});
