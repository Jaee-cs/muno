import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/features/transactions/transaction_provider.dart';
import 'dashboard_repository.dart';

/// Dashboard state notifier
class DashboardNotifier extends StateNotifier<AsyncValue<DashboardData?>> {
  final DashboardRepository _repository;
  final Ref _ref;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  DashboardNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getDashboardStream(user.uid).listen(
          (data) => state = AsyncValue.data(data),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data(null);
      }
    });
    // Refresh dashboard when transactions change (balances/totals stay in sync).
    _ref.listen(transactionsProvider, (previous, next) {
      if (_auth.currentUser != null) _refreshSilently();
    });
  }

  /// Refresh dashboard data
  Future<void> refresh() async {
    final user = _auth.currentUser;
    if (user == null) return;
    
    state = const AsyncValue.loading();
    await _load(user.uid);
  }

  /// Recompute dashboard data without clearing the current UI.
  Future<void> _refreshSilently() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _load(user.uid, showLoading: false);
  }

  Future<void> _load(String uid, {bool showLoading = true}) async {
    try {
      final data = await _repository.getDashboardData(uid);
      state = AsyncValue.data(data);
    } catch (e, stackTrace) {
      if (showLoading || state.valueOrNull == null) {
        state = AsyncValue.error(e, stackTrace);
      }
    }
  }
}

/// Provider for dashboard state
final dashboardProvider = StateNotifierProvider<DashboardNotifier, AsyncValue<DashboardData?>>((ref) {
  final repository = ref.watch(dashboardRepositoryProvider);
  return DashboardNotifier(repository, ref);
});