import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/utils/formatters.dart';
import 'transaction_repository.dart';

/// Transactions state notifier
class TransactionsNotifier extends StateNotifier<AsyncValue<List<Transaction>>> {
  final TransactionRepository _repository;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  TransactionsNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getTransactionsStream(user.uid, limit: AppConstants.defaultPageSize).listen(
          (transactions) => state = AsyncValue.data(transactions),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data([]);
      }
    });
  }

  Future<Transaction> addTransaction({
    required String type,
    required double amount,
    required DateTime date,
    String? note,
    String? categoryId,
    String? walletId,
    String? fromWalletId,
    String? toWalletId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw TransactionException('User not logged in');
    
    state = const AsyncValue.loading();
    try {
      final transaction = await _repository.addTransaction(
        uid: user.uid,
        type: type,
        amount: amount,
        date: date,
        note: note,
        categoryId: categoryId,
        walletId: walletId,
        fromWalletId: fromWalletId,
        toWalletId: toWalletId,
      );
      return transaction;
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> updateTransaction({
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
    final user = _auth.currentUser;
    if (user == null) throw TransactionException('User not logged in');
    
    try {
      await _repository.updateTransaction(
        uid: user.uid,
        transactionId: transactionId,
        type: type,
        amount: amount,
        date: date,
        note: note,
        categoryId: categoryId,
        walletId: walletId,
        fromWalletId: fromWalletId,
        toWalletId: toWalletId,
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> deleteTransaction(String transactionId) async {
    final user = _auth.currentUser;
    if (user == null) throw TransactionException('User not logged in');
    
    try {
      await _repository.deleteTransaction(user.uid, transactionId);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }
}

/// Provider for transactions state
final transactionsProvider = StateNotifierProvider<TransactionsNotifier, AsyncValue<List<Transaction>>>((ref) {
  final repository = ref.watch(transactionRepositoryProvider);
  return TransactionsNotifier(repository);
});

/// Provider for recent transactions (dashboard)
final recentTransactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final auth = firebase_auth.FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null) return [];
  return repository.getRecentTransactions(user.uid, limit: 5);
});

/// Provider for monthly totals (dashboard)
final monthlyTotalsProvider = FutureProvider.family<({double income, double expense}), DateTime>((ref, month) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final auth = firebase_auth.FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null) return (income: 0.0, expense: 0.0);
  return repository.getMonthlyTotals(user.uid, month);
});

/// Provider for expense by category (statistics)
final expenseByCategoryProvider = FutureProvider.family<Map<String, double>, ({DateTime start, DateTime end})>((ref, params) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final auth = firebase_auth.FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null) return {};
  return repository.getExpenseByCategory(user.uid, params.start, params.end);
});

/// Provider for expense by time slot (statistics bar chart)
final expenseByTimeSlotProvider = FutureProvider.family<Map<DateTime, double>, ({DateTime start, DateTime end, String granularity})>((ref, params) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final auth = firebase_auth.FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null) return {};
  return repository.getExpenseByTimeSlot(user.uid, params.start, params.end, params.granularity);
});