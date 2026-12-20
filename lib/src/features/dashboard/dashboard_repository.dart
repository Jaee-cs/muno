import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/features/transactions/transaction_repository.dart' as txn;
import 'package:muno/src/features/wallets/wallet_repository.dart';

/// Dashboard data model
class DashboardData {
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final List<txn.Transaction> recentTransactions;

  const DashboardData({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.recentTransactions,
  });

  double get monthlyNet => monthlyIncome - monthlyExpense;
}

/// Dashboard repository - computes aggregated data from wallet + transactions
class DashboardRepository {
  final WalletRepository _walletRepository = WalletRepository();
  final txn.TransactionRepository _transactionRepository = txn.TransactionRepository();

  /// Get total balance across all wallets (including inactive)
  Future<double> getTotalBalance(String uid) async {
    return _walletRepository.computeAllBalances(uid).then((balances) {
      double total = 0;
      balances.forEach((_, balance) => total += balance);
      return total;
    });
  }

  /// Get monthly income/expense totals
  Future<({double income, double expense})> getMonthlyTotals(String uid, DateTime month) async {
    return _transactionRepository.getMonthlyTotals(uid, month);
  }

  /// Get recent transactions (for dashboard)
  Future<List<txn.Transaction>> getRecentTransactions(String uid, {int limit = 5}) async {
    return _transactionRepository.getRecentTransactions(uid, limit: limit);
  }

  /// Get all dashboard data at once
  Future<DashboardData> getDashboardData(String uid) async {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    
    final results = await Future.wait([
      getTotalBalance(uid),
      getMonthlyTotals(uid, currentMonth),
      getRecentTransactions(uid, limit: 5),
    ]);

    return DashboardData(
      totalBalance: results[0] as double,
      monthlyIncome: (results[1] as ({double income, double expense})).income,
      monthlyExpense: (results[1] as ({double income, double expense})).expense,
      recentTransactions: results[2] as List<txn.Transaction>,
    );
  }

  /// Stream of dashboard data for real-time updates
  Stream<DashboardData> getDashboardStream(String uid) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);

    return _walletRepository.getWalletsStream(uid).asyncMap((wallets) async {
      final balances = await _walletRepository.computeAllBalances(uid);
      double totalBalance = 0;
      balances.forEach((_, balance) => totalBalance += balance);

      final monthly = await _transactionRepository.getMonthlyTotals(uid, currentMonth);
      final recent = await _transactionRepository.getRecentTransactions(uid, limit: 5);

      return DashboardData(
        totalBalance: totalBalance,
        monthlyIncome: monthly.income,
        monthlyExpense: monthly.expense,
        recentTransactions: recent,
      );
    });
  }
}

/// Provider for DashboardRepository
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository();
});