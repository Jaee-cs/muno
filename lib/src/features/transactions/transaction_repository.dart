import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/utils/formatters.dart';

/// Transaction type enum
enum TransactionType { income, expense, transfer }

/// Transaction model
class Transaction {
  final String id;
  final String userId;
  final String type; // income, expense, transfer
  final double amount;
  final DateTime date;
  final String? note;
  final String? categoryId;
  final String? walletId; // for income/expense
  final String? fromWalletId; // for transfer
  final String? toWalletId; // for transfer
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Transaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.date,
    this.note,
    this.categoryId,
    this.walletId,
    this.fromWalletId,
    this.toWalletId,
    this.createdAt,
    this.updatedAt,
  });

  factory Transaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Transaction(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: data['type'] ?? 'expense',
      amount: (data['amount'] ?? 0).toDouble(),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      note: data['note'],
      categoryId: data['categoryId'],
      walletId: data['walletId'],
      fromWalletId: data['fromWalletId'],
      toWalletId: data['toWalletId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'userId': userId,
      'type': type,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    
    if (note != null && note!.isNotEmpty) map['note'] = note;
    if (categoryId != null) map['categoryId'] = categoryId;
    if (walletId != null) map['walletId'] = walletId;
    if (fromWalletId != null) map['fromWalletId'] = fromWalletId;
    if (toWalletId != null) map['toWalletId'] = toWalletId;
    
    return map;
  }

  Transaction copyWith({
    String? type,
    double? amount,
    DateTime? date,
    String? note,
    String? categoryId,
    String? walletId,
    String? fromWalletId,
    String? toWalletId,
  }) {
    return Transaction(
      id: id,
      userId: userId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      note: note ?? this.note,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      fromWalletId: fromWalletId ?? this.fromWalletId,
      toWalletId: toWalletId ?? this.toWalletId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Check if this is a transfer
  bool get isTransfer => type == 'transfer';
  
  /// Check if this is income
  bool get isIncome => type == 'income';
  
  /// Check if this is expense
  bool get isExpense => type == 'expense';
}

/// Transaction repository
class TransactionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream of all transactions for a user (newest first)
  Stream<List<Transaction>> getTransactionsStream(String uid, {int? limit}) {
    Query query = _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .orderBy('date', descending: true)
        .orderBy('createdAt', descending: true);
    
    if (limit != null) {
      query = query.limit(limit);
    }
    
    return query.snapshots().map(
      (snapshot) => snapshot.docs.map(Transaction.fromFirestore).toList()
    );
  }

  /// Stream of transactions filtered by month
  Stream<List<Transaction>> getTransactionsByMonthStream(String uid, DateTime monthStart, DateTime monthEnd) {
    return _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(monthStart))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(monthEnd))
        .orderBy('date', descending: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Transaction.fromFirestore).toList());
  }

  /// Stream of transactions filtered by type
  Stream<List<Transaction>> getTransactionsByTypeStream(String uid, String type) {
    return _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: type)
        .orderBy('date', descending: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Transaction.fromFirestore).toList());
  }

  /// Get transaction by ID
  Future<Transaction?> getTransaction(String uid, String transactionId) async {
    final doc = await _firestore
        .collection(AppConstants.transactionsCollection)
        .doc(transactionId)
        .get();
    if (!doc.exists || doc.data()!['userId'] != uid) return null;
    return Transaction.fromFirestore(doc);
  }

  /// Add new transaction (with validation)
  Future<Transaction> addTransaction({
    required String uid,
    required String type,
    required double amount,
    required DateTime date,
    String? note,
    String? categoryId,
    String? walletId,
    String? fromWalletId,
    String? toWalletId,
  }) async {
    // Validate
    if (amount <= 0) {
      throw TransactionException('Nominal harus lebih dari 0');
    }

    if (type == 'income' || type == 'expense') {
      if (categoryId == null || categoryId.isEmpty) {
        throw TransactionException('Kategori wajib dipilih');
      }
      if (walletId == null || walletId.isEmpty) {
        throw TransactionException('Wallet wajib dipilih');
      }
      // Verify category is active and matches type
      final catDoc = await _firestore.collection(AppConstants.categoriesCollection).doc(categoryId).get();
      if (!catDoc.exists || catDoc.data()!['userId'] != uid) {
        throw TransactionException('Kategori tidak valid');
      }
      if (catDoc.data()!['type'] != type) {
        throw TransactionException('Kategori tidak sesuai tipe transaksi');
      }
      if (catDoc.data()!['isActive'] != true) {
        throw TransactionException('Kategori tidak aktif');
      }
      // Verify wallet is active
      final walletDoc = await _firestore.collection(AppConstants.walletsCollection).doc(walletId).get();
      if (!walletDoc.exists || walletDoc.data()!['userId'] != uid) {
        throw TransactionException('Wallet tidak valid');
      }
      if (walletDoc.data()!['isActive'] != true) {
        throw TransactionException('Wallet tidak aktif');
      }
    } else if (type == 'transfer') {
      if (fromWalletId == null || fromWalletId.isEmpty) {
        throw TransactionException('Wallet asal wajib dipilih');
      }
      if (toWalletId == null || toWalletId.isEmpty) {
        throw TransactionException('Wallet tujuan wajib dipilih');
      }
      if (fromWalletId == toWalletId) {
        throw TransactionException('Wallet asal dan tujuan harus berbeda');
      }
      // Verify both wallets are active and owned by user
      for (final wId in [fromWalletId, toWalletId]) {
        final walletDoc = await _firestore.collection(AppConstants.walletsCollection).doc(wId).get();
        if (!walletDoc.exists || walletDoc.data()!['userId'] != uid) {
          throw TransactionException('Wallet tidak valid');
        }
        if (walletDoc.data()!['isActive'] != true) {
          throw TransactionException('Wallet tidak aktif');
        }
      }
    }

    final docRef = await _firestore.collection(AppConstants.transactionsCollection).add({
      'userId': uid,
      'type': type,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'note': note?.trim().isNotEmpty == true ? note!.trim() : null,
      'categoryId': type == 'transfer' ? null : categoryId,
      'walletId': type == 'transfer' ? null : walletId,
      'fromWalletId': type == 'transfer' ? fromWalletId : null,
      'toWalletId': type == 'transfer' ? toWalletId : null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final doc = await docRef.get();
    return Transaction.fromFirestore(doc);
  }

  /// Update transaction (replaces document, recalculates from new data)
  Future<void> updateTransaction({
    required String uid,
    required String transactionId,
    required String type,
    required double amount,
    required DateTime date,
    String? note,
    String? categoryId,
    String? walletId,
    String? fromWalletId,
    String? toWalletId,
  }) async {
    // Validate same as add
    if (amount <= 0) {
      throw TransactionException('Nominal harus lebih dari 0');
    }

    final existingDoc = await _firestore
        .collection(AppConstants.transactionsCollection)
        .doc(transactionId)
        .get();
    if (!existingDoc.exists || existingDoc.data()!['userId'] != uid) {
      throw TransactionException('Transaksi tidak ditemukan');
    }

    if (type == 'income' || type == 'expense') {
      if (categoryId == null || categoryId.isEmpty) {
        throw TransactionException('Kategori wajib dipilih');
      }
      if (walletId == null || walletId.isEmpty) {
        throw TransactionException('Wallet wajib dipilih');
      }
      final catDoc = await _firestore.collection(AppConstants.categoriesCollection).doc(categoryId).get();
      if (!catDoc.exists || catDoc.data()!['userId'] != uid) {
        throw TransactionException('Kategori tidak valid');
      }
      if (catDoc.data()!['type'] != type) {
        throw TransactionException('Kategori tidak sesuai tipe transaksi');
      }
      if (catDoc.data()!['isActive'] != true) {
        throw TransactionException('Kategori tidak aktif');
      }
      final walletDoc = await _firestore.collection(AppConstants.walletsCollection).doc(walletId).get();
      if (!walletDoc.exists || walletDoc.data()!['userId'] != uid) {
        throw TransactionException('Wallet tidak valid');
      }
      if (walletDoc.data()!['isActive'] != true) {
        throw TransactionException('Wallet tidak aktif');
      }
    } else if (type == 'transfer') {
      if (fromWalletId == null || fromWalletId.isEmpty) {
        throw TransactionException('Wallet asal wajib dipilih');
      }
      if (toWalletId == null || toWalletId.isEmpty) {
        throw TransactionException('Wallet tujuan wajib dipilih');
      }
      if (fromWalletId == toWalletId) {
        throw TransactionException('Wallet asal dan tujuan harus berbeda');
      }
      for (final wId in [fromWalletId, toWalletId]) {
        final walletDoc = await _firestore.collection(AppConstants.walletsCollection).doc(wId).get();
        if (!walletDoc.exists || walletDoc.data()!['userId'] != uid) {
          throw TransactionException('Wallet tidak valid');
        }
        if (walletDoc.data()!['isActive'] != true) {
          throw TransactionException('Wallet tidak aktif');
        }
      }
    }

    await _firestore.collection(AppConstants.transactionsCollection).doc(transactionId).update({
      'type': type,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'note': note?.trim().isNotEmpty == true ? note!.trim() : FieldValue.delete(),
      'categoryId': type == 'transfer' ? FieldValue.delete() : categoryId,
      'walletId': type == 'transfer' ? FieldValue.delete() : walletId,
      'fromWalletId': type == 'transfer' ? fromWalletId : FieldValue.delete(),
      'toWalletId': type == 'transfer' ? toWalletId : FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete transaction
  Future<void> deleteTransaction(String uid, String transactionId) async {
    final doc = await _firestore
        .collection(AppConstants.transactionsCollection)
        .doc(transactionId)
        .get();
    if (!doc.exists || doc.data()!['userId'] != uid) {
      throw TransactionException('Transaksi tidak ditemukan');
    }
    await _firestore.collection(AppConstants.transactionsCollection).doc(transactionId).delete();
  }

  /// Get monthly income/expense totals for dashboard
  Future<({double income, double expense})> getMonthlyTotals(String uid, DateTime month) async {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    final snapshot = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
        .get();

    double income = 0;
    double expense = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final type = data['type'] as String?;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;

      if (type == 'income') {
        income += amount;
      } else if (type == 'expense') {
        expense += amount;
      }
    }

    return (income: income, expense: expense);
  }

  /// Get recent transactions (for dashboard)
  Future<List<Transaction>> getRecentTransactions(String uid, {int limit = 5}) async {
    final snapshot = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .orderBy('date', descending: true)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map(Transaction.fromFirestore).toList();
  }

  /// Get expense by category for a period (for statistics)
  Future<Map<String, double>> getExpenseByCategory(
    String uid, 
    DateTime start, 
    DateTime end,
  ) async {
    final snapshot = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    final Map<String, double> categoryTotals = {};

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final catId = data['categoryId'] as String?;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;

      if (catId != null) {
        categoryTotals[catId] = (categoryTotals[catId] ?? 0) + amount;
      }
    }

    return categoryTotals;
  }

  /// Get expense by time slot for bar chart (for statistics)
  Future<Map<DateTime, double>> getExpenseByTimeSlot(
    String uid,
    DateTime start,
    DateTime end,
    String granularity, // 'daily', 'weekly', 'monthly'
  ) async {
    final snapshot = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    final Map<DateTime, double> slotTotals = {};

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final date = (data['date'] as Timestamp?)?.toDate() ?? DateTime.now();
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;

      DateTime slotKey;
      if (granularity == 'daily') {
        slotKey = DateTime(date.year, date.month, date.day);
      } else if (granularity == 'weekly') {
        // Start of week (Monday)
        final diff = date.weekday - 1;
        slotKey = DateTime(date.year, date.month, date.day).subtract(Duration(days: diff));
      } else { // monthly
        slotKey = DateTime(date.year, date.month, 1);
      }

      slotTotals[slotKey] = (slotTotals[slotKey] ?? 0) + amount;
    }

    return slotTotals;
  }
}

/// Transaction exception
class TransactionException implements Exception {
  final String message;
  const TransactionException(this.message);
  
  @override
  String toString() => message;
}

/// Provider for TransactionRepository
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository();
});