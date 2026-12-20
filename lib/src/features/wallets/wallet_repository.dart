import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/utils/formatters.dart';

/// Wallet model
class Wallet {
  final String id;
  final String userId;
  final String name;
  final String type; // Cash, Bank, E-Wallet
  final double initialBalance;
  final String icon;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Wallet({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.icon,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory Wallet.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Wallet(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      type: data['type'] ?? 'Cash',
      initialBalance: (data['initialBalance'] ?? 0).toDouble(),
      icon: data['icon'] ?? 'wallet',
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'type': type,
      'initialBalance': initialBalance,
      'icon': icon,
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Wallet copyWith({
    String? name,
    String? type,
    double? initialBalance,
    String? icon,
    bool? isActive,
  }) {
    return Wallet(
      id: id,
      userId: userId,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Wallet with computed balance
class WalletWithBalance {
  final Wallet wallet;
  final double balance;

  const WalletWithBalance({required this.wallet, required this.balance});

  String get formattedBalance => CurrencyFormatter.format(balance);
}

/// Wallet repository
class WalletRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream of all wallets for a user (including inactive)
  Stream<List<Wallet>> getWalletsStream(String uid) {
    return _firestore
        .collection(AppConstants.walletsCollection)
        .where('userId', isEqualTo: uid)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Wallet.fromFirestore).toList());
  }

  /// Stream of active wallets only (for transaction forms)
  Stream<List<Wallet>> getActiveWalletsStream(String uid) {
    return _firestore
        .collection(AppConstants.walletsCollection)
        .where('userId', isEqualTo: uid)
        .where('isActive', isEqualTo: true)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Wallet.fromFirestore).toList());
  }

  /// Get wallet by ID
  Future<Wallet?> getWallet(String uid, String walletId) async {
    final doc = await _firestore
        .collection(AppConstants.walletsCollection)
        .doc(walletId)
        .get();
    if (!doc.exists || doc.data()!['userId'] != uid) return null;
    return Wallet.fromFirestore(doc);
  }

  /// Add new wallet
  Future<Wallet> addWallet({
    required String uid,
    required String name,
    required String type,
    required double initialBalance,
    required String icon,
  }) async {
    // Validate
    if (name.trim().length < AppConstants.minNameLength) {
      throw WalletException('Nama minimal ${AppConstants.minNameLength} karakter');
    }
    if (!AppConstants.walletTypes.contains(type)) {
      throw WalletException('Tipe wallet tidak valid');
    }
    if (initialBalance < 0) {
      throw WalletException('Saldo awal tidak boleh negatif');
    }

    // Check unique name (case-insensitive)
    final existing = await _firestore
        .collection(AppConstants.walletsCollection)
        .where('userId', isEqualTo: uid)
        .where('name', isEqualTo: name.trim())
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      throw WalletException('Nama sudah dipakai');
    }

    final docRef = await _firestore.collection(AppConstants.walletsCollection).add({
      'userId': uid,
      'name': name.trim(),
      'type': type,
      'initialBalance': initialBalance,
      'icon': icon,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final doc = await docRef.get();
    return Wallet.fromFirestore(doc);
  }

  /// Update wallet
  Future<void> updateWallet({
    required String uid,
    required String walletId,
    String? name,
    String? type,
    double? initialBalance,
    String? icon,
    bool? isActive,
  }) async {
    final wallet = await getWallet(uid, walletId);
    if (wallet == null) throw WalletException('Wallet tidak ditemukan');

    final updates = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};

    if (name != null && name.trim() != wallet.name) {
      if (name.trim().length < AppConstants.minNameLength) {
        throw WalletException('Nama minimal ${AppConstants.minNameLength} karakter');
      }
      // Check unique name (case-insensitive)
      final existing = await _firestore
          .collection(AppConstants.walletsCollection)
          .where('userId', isEqualTo: uid)
          .where('name', isEqualTo: name.trim())
          .limit(1)
          .get();
      if (existing.docs.any((d) => d.id != walletId)) {
        throw WalletException('Nama sudah dipakai');
      }
      updates['name'] = name.trim();
    }

    if (type != null && type != wallet.type) {
      if (!AppConstants.walletTypes.contains(type)) {
        throw WalletException('Tipe wallet tidak valid');
      }
      updates['type'] = type;
    }

    if (initialBalance != null && initialBalance != wallet.initialBalance) {
      if (initialBalance < 0) {
        throw WalletException('Saldo awal tidak boleh negatif');
      }
      updates['initialBalance'] = initialBalance;
    }

    if (icon != null && icon != wallet.icon) {
      updates['icon'] = icon;
    }

    if (isActive != null && isActive != wallet.isActive) {
      updates['isActive'] = isActive;
    }

    if (updates.length > 1) { // More than just updatedAt
      await _firestore
          .collection(AppConstants.walletsCollection)
          .doc(walletId)
          .update(updates);
    }
  }

  /// Delete or deactivate wallet
  /// If wallet has transactions -> soft delete (isActive = false)
  /// If no transactions -> hard delete
  Future<void> deleteWallet(String uid, String walletId) async {
    final wallet = await getWallet(uid, walletId);
    if (wallet == null) throw WalletException('Wallet tidak ditemukan');

    final hasTransactions = await _isWalletUsedInTransactions(uid, walletId);

    if (hasTransactions) {
      // Soft delete
      await _firestore
          .collection(AppConstants.walletsCollection)
          .doc(walletId)
          .update({'isActive': false, 'updatedAt': FieldValue.serverTimestamp()});
    } else {
      // Hard delete
      await _firestore.collection(AppConstants.walletsCollection).doc(walletId).delete();
    }
  }

  /// Check if wallet is referenced in any transaction
  Future<bool> _isWalletUsedInTransactions(String uid, String walletId) async {
    // Check as walletId (income/expense)
    final asWallet = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('walletId', isEqualTo: walletId)
        .limit(1)
        .get();
    if (asWallet.docs.isNotEmpty) return true;

    // Check as fromWalletId (transfer)
    final asFrom = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('fromWalletId', isEqualTo: walletId)
        .limit(1)
        .get();
    if (asFrom.docs.isNotEmpty) return true;

    // Check as toWalletId (transfer)
    final asTo = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .where('toWalletId', isEqualTo: walletId)
        .limit(1)
        .get();

    return asTo.docs.isNotEmpty;
  }

  /// Compute wallet balance from transactions
  /// balance = initialBalance + ΣIncome - ΣExpense + ΣTransferMasuk - ΣTransferKeluar
  Future<double> computeWalletBalance(String uid, String walletId) async {
    final wallet = await getWallet(uid, walletId);
    if (wallet == null) return 0;

    double balance = wallet.initialBalance;

    // Get all transactions for this wallet
    final transactions = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .get();

    for (final doc in transactions.docs) {
      final data = doc.data();
      final type = data['type'] as String?;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;

      if (type == 'income' && data['walletId'] == walletId) {
        balance += amount;
      } else if (type == 'expense' && data['walletId'] == walletId) {
        balance -= amount;
      } else if (type == 'transfer') {
        if (data['toWalletId'] == walletId) {
          balance += amount;
        } else if (data['fromWalletId'] == walletId) {
          balance -= amount;
        }
      }
    }

    return balance;
  }

  /// Compute balances for multiple wallets efficiently
  Future<Map<String, double>> computeAllBalances(String uid) async {
    final wallets = await _firestore
        .collection(AppConstants.walletsCollection)
        .where('userId', isEqualTo: uid)
        .get();

    if (wallets.docs.isEmpty) return {};

    final balances = <String, double>{};

    // Initialize with initial balances
    for (final doc in wallets.docs) {
      final data = doc.data();
      balances[doc.id] = (data['initialBalance'] as num? ?? 0).toDouble();
    }

    // Get all transactions for user
    final transactions = await _firestore
        .collection(AppConstants.transactionsCollection)
        .where('userId', isEqualTo: uid)
        .get();

    for (final doc in transactions.docs) {
      final data = doc.data();
      final type = data['type'] as String?;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;

      if (type == 'income') {
        final wId = data['walletId'] as String?;
        if (wId != null && balances.containsKey(wId)) {
          balances[wId] = (balances[wId] ?? 0) + amount;
        }
      } else if (type == 'expense') {
        final wId = data['walletId'] as String?;
        if (wId != null && balances.containsKey(wId)) {
          balances[wId] = (balances[wId] ?? 0) - amount;
        }
      } else if (type == 'transfer') {
        final fromId = data['fromWalletId'] as String?;
        final toId = data['toWalletId'] as String?;
        if (fromId != null && balances.containsKey(fromId)) {
          balances[fromId] = (balances[fromId] ?? 0) - amount;
        }
        if (toId != null && balances.containsKey(toId)) {
          balances[toId] = (balances[toId] ?? 0) + amount;
        }
      }
    }

    return balances;
  }
}

/// Wallet exception
class WalletException implements Exception {
  final String message;
  const WalletException(this.message);
  
  @override
  String toString() => message;
}

/// Provider for WalletRepository
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository();
});