import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/features/categories/category_provider.dart';
import 'package:muno/src/features/transactions/transaction_provider.dart';
import 'statistics_repository.dart';

/// Current statistics mode (single source of truth for the UI segment).
final statisticsModeProvider = StateProvider<StatisticsMode>((ref) => StatisticsMode.monthly);

/// Statistics state notifier
class StatisticsNotifier extends StateNotifier<AsyncValue<StatisticsData?>> {
  final StatisticsRepository _repository;
  final Ref _ref;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  StatisticsNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  StatisticsMode get currentMode => _ref.read(statisticsModeProvider);

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _loadStatistics();
      } else {
        state = const AsyncValue.data(null);
      }
    });
    // Refresh statistics whenever transactions change so trends stay in sync.
    _ref.listen(transactionsProvider, (previous, next) {
      if (_auth.currentUser != null) _loadStatistics();
    });
  }

  Future<void> _loadStatistics() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final mode = _ref.read(statisticsModeProvider);
    try {
      final categoriesAsync = _ref.read(categoriesProvider);
      final categories = categoriesAsync.valueOrNull ?? [];

      final data = await _repository.getStatistics(user.uid, mode, categories);
      state = AsyncValue.data(data);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  void setMode(StatisticsMode mode) {
    _ref.read(statisticsModeProvider.notifier).state = mode;
    _loadStatistics();
  }

  Future<void> refresh() async {
    await _loadStatistics();
  }
}

/// Provider for statistics state
final statisticsProvider = StateNotifierProvider<StatisticsNotifier, AsyncValue<StatisticsData?>>((ref) {
  final repository = ref.watch(statisticsRepositoryProvider);
  return StatisticsNotifier(repository, ref);
});