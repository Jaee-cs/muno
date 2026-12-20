import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/features/categories/category_repository.dart';
import 'package:muno/src/features/transactions/transaction_repository.dart' as txn;

/// Statistics mode
enum StatisticsMode { daily, weekly, monthly }

/// Data for donut chart (expense by category)
class CategoryExpenseData {
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final double amount;
  final double percentage;

  const CategoryExpenseData({
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.amount,
    required this.percentage,
  });
}

/// Data for bar chart (expense by time slot)
class TimeSlotExpenseData {
  final DateTime slotStart;
  final DateTime slotEnd;
  final String label;
  final double amount;

  const TimeSlotExpenseData({
    required this.slotStart,
    required this.slotEnd,
    required this.label,
    required this.amount,
  });
}

/// Statistics data model
class StatisticsData {
  final StatisticsMode mode;
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<CategoryExpenseData> categoryExpenses;
  final List<TimeSlotExpenseData> timeSlotExpenses;
  final double totalExpense;

  const StatisticsData({
    required this.mode,
    required this.periodStart,
    required this.periodEnd,
    required this.categoryExpenses,
    required this.timeSlotExpenses,
    required this.totalExpense,
  });

  bool get isEmpty => totalExpense == 0;
}

/// Statistics repository - computes expense analytics
class StatisticsRepository {
  final txn.TransactionRepository _transactionRepository = txn.TransactionRepository();

  /// Get expense by category for a period
  Future<List<CategoryExpenseData>> getExpenseByCategory(
    String uid,
    DateTime start,
    DateTime end,
    List<Category> categories,
  ) async {
    final expenseMap = await _transactionRepository.getExpenseByCategory(uid, start, end);
    
    final List<CategoryExpenseData> result = [];
    double total = 0;
    
    for (final entry in expenseMap.entries) {
      Category? cat;
      for (final c in categories) {
        if (c.id == entry.key) {
          cat = c;
          break;
        }
      }
      result.add(CategoryExpenseData(
        categoryId: entry.key,
        categoryName: cat?.name ?? 'Kategori tidak ditemukan',
        categoryIcon: cat?.icon ?? 'category',
        amount: entry.value,
        percentage: 0, // Will calculate after total
      ));
      total += entry.value;
    }

    // Calculate percentages
    for (int i = 0; i < result.length; i++) {
      final pct = total > 0 ? (result[i].amount / total * 100).toDouble() : 0.0;
      result[i] = CategoryExpenseData(
        categoryId: result[i].categoryId,
        categoryName: result[i].categoryName,
        categoryIcon: result[i].categoryIcon,
        amount: result[i].amount,
        percentage: pct,
      );
    }

    // Sort by amount descending
    result.sort((a, b) => b.amount.compareTo(a.amount));
    
    return result;
  }

  /// Get expense by time slot for bar chart
  Future<List<TimeSlotExpenseData>> getExpenseByTimeSlot(
    String uid,
    StatisticsMode mode,
  ) async {
    final now = DateTime.now();
    late DateTime start;
    late DateTime end;
    late String granularity;
    late List<TimeSlotExpenseData> Function(Map<DateTime, double>, DateTime) buildSlots;

    switch (mode) {
      case StatisticsMode.daily:
        // Last 7 days
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        start = end.subtract(const Duration(days: 6));
        granularity = 'daily';
        buildSlots = _buildDailySlots;
        break;
      case StatisticsMode.weekly:
        // Last 8 weeks
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        start = DateTime(end.year, end.month, end.day).subtract(const Duration(days: 49)); // 7 weeks = 49 days
        granularity = 'weekly';
        buildSlots = _buildWeeklySlots;
        break;
      case StatisticsMode.monthly:
        // Last 12 months
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        start = DateTime(now.year - 1, now.month, 1);
        granularity = 'monthly';
        buildSlots = _buildMonthlySlots;
        break;
    }

    final slotMap = await _transactionRepository.getExpenseByTimeSlot(uid, start, end, granularity);
    return buildSlots(slotMap, now);
  }

  List<TimeSlotExpenseData> _buildDailySlots(Map<DateTime, double> slotMap, DateTime now) {
    final List<TimeSlotExpenseData> slots = [];
    final today = DateTime(now.year, now.month, now.day);
    
    for (int i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      final key = DateTime(date.year, date.month, date.day);
      final amount = slotMap[key] ?? 0.0;
      slots.add(TimeSlotExpenseData(
        slotStart: date,
        slotEnd: date.add(const Duration(days: 1)),
        label: _formatDayLabel(date, i),
        amount: amount,
      ));
    }
    return slots;
  }

  List<TimeSlotExpenseData> _buildWeeklySlots(Map<DateTime, double> slotMap, DateTime now) {
    final List<TimeSlotExpenseData> slots = [];
    // Start of current week (Monday)
    final currentWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final currentWeekStartDate = DateTime(currentWeekStart.year, currentWeekStart.month, currentWeekStart.day);

    for (int i = 7; i >= 0; i--) {
      final weekStart = currentWeekStartDate.subtract(Duration(days: i * 7));
      final weekEnd = weekStart.add(const Duration(days: 6));
      final key = weekStart;
      final amount = slotMap[key] ?? 0.0;
      slots.add(TimeSlotExpenseData(
        slotStart: weekStart,
        slotEnd: weekEnd,
        label: _formatWeekLabel(weekStart),
        amount: amount,
      ));
    }
    return slots;
  }

  List<TimeSlotExpenseData> _buildMonthlySlots(Map<DateTime, double> slotMap, DateTime now) {
    final List<TimeSlotExpenseData> slots = [];

    for (int i = 11; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      final nextMonth = DateTime(monthDate.year, monthDate.month + 1, 1);
      final key = monthDate;
      final amount = slotMap[key] ?? 0;
      slots.add(TimeSlotExpenseData(
        slotStart: monthDate,
        slotEnd: nextMonth.subtract(const Duration(days: 1)),
        label: _formatMonthShort(monthDate),
        amount: amount,
      ));
    }
    return slots;
  }

  String _formatDayLabel(DateTime date, int daysAgo) {
    if (daysAgo == 0) return 'Hari ini';
    if (daysAgo == 1) return 'Kemarin';
    const days = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    return days[date.weekday % 7];
  }

  String _formatWeekLabel(DateTime date) {
    // Compact label for weekly bars (8 bars): show day/month of week start.
    return '${date.day} ${_formatMonthShort(date)}';
  }

  String _formatMonthShort(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return months[date.month - 1];
  }

  /// Get complete statistics data for a mode
  Future<StatisticsData> getStatistics(
    String uid,
    StatisticsMode mode,
    List<Category> categories,
  ) async {
    final now = DateTime.now();
    late DateTime start;
    late DateTime end;

    switch (mode) {
      case StatisticsMode.daily:
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        start = end.subtract(const Duration(days: 6));
        break;
      case StatisticsMode.weekly:
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        start = DateTime(end.year, end.month, end.day).subtract(const Duration(days: 49)); // 7 weeks = 49 days
        break;
      case StatisticsMode.monthly:
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        start = DateTime(now.year - 1, now.month, 1);
        break;
    }

    final results = await Future.wait([
      getExpenseByCategory(uid, start, end, categories),
      getExpenseByTimeSlot(uid, mode),
    ]);

    final categoryExpenses = results[0] as List<CategoryExpenseData>;
    final timeSlotExpenses = results[1] as List<TimeSlotExpenseData>;
    final totalExpense = categoryExpenses.fold(0.0, (running, e) => running + e.amount);

    return StatisticsData(
      mode: mode,
      periodStart: start,
      periodEnd: end,
      categoryExpenses: categoryExpenses,
      timeSlotExpenses: timeSlotExpenses,
      totalExpense: totalExpense,
    );
  }
}

/// Provider for StatisticsRepository
final statisticsRepositoryProvider = Provider<StatisticsRepository>((ref) {
  return StatisticsRepository();
});