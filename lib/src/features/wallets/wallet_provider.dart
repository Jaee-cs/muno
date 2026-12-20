import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/features/transactions/transaction_provider.dart';
import 'wallet_repository.dart';

/// Wallets state notifier
class WalletsNotifier extends StateNotifier<AsyncValue<List<Wallet>>> {
  final WalletRepository _repository;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  WalletsNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getWalletsStream(user.uid).listen(
          (wallets) => state = AsyncValue.data(wallets),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data([]);
      }
    });
  }

  Future<Wallet> addWallet({
    required String name,
    required String type,
    required double initialBalance,
    required String icon,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw WalletException('User not logged in');
    
    state = const AsyncValue.loading();
    try {
      final wallet = await _repository.addWallet(
        uid: user.uid,
        name: name,
        type: type,
        initialBalance: initialBalance,
        icon: icon,
      );
      // State will update via stream
      return wallet;
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> updateWallet({
    required String walletId,
    String? name,
    String? type,
    double? initialBalance,
    String? icon,
    bool? isActive,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw WalletException('User not logged in');
    
    try {
      await _repository.updateWallet(
        uid: user.uid,
        walletId: walletId,
        name: name,
        type: type,
        initialBalance: initialBalance,
        icon: icon,
        isActive: isActive,
      );
      // State will update via stream
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> deleteWallet(String walletId) async {
    final user = _auth.currentUser;
    if (user == null) throw WalletException('User not logged in');
    
    try {
      await _repository.deleteWallet(user.uid, walletId);
      // State will update via stream
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }
}

/// Provider for wallets state
final walletsProvider = StateNotifierProvider<WalletsNotifier, AsyncValue<List<Wallet>>>((ref) {
  final repository = ref.watch(walletRepositoryProvider);
  return WalletsNotifier(repository);
});

/// Provider for active wallets only (for transaction forms)
final activeWalletsProvider = StateNotifierProvider<ActiveWalletsNotifier, AsyncValue<List<Wallet>>>((ref) {
  final repository = ref.watch(walletRepositoryProvider);
  return ActiveWalletsNotifier(repository);
});

class ActiveWalletsNotifier extends StateNotifier<AsyncValue<List<Wallet>>> {
  final WalletRepository _repository;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  ActiveWalletsNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getActiveWalletsStream(user.uid).listen(
          (wallets) => state = AsyncValue.data(wallets),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data([]);
      }
    });
  }
}

/// Provider for wallet with balance (for dashboard)
final walletBalancesProvider = FutureProvider.family<Map<String, double>, String>((ref, uid) async {
  // Keep balances in sync whenever wallets or transactions change.
  ref.watch(walletsProvider);
  ref.watch(transactionsProvider);
  final repository = ref.watch(walletRepositoryProvider);
  return repository.computeAllBalances(uid);
});

/// Provider for single wallet balance
final walletBalanceProvider = FutureProvider.family<double, ({String uid, String walletId})>((ref, params) async {
  ref.watch(transactionsProvider);
  final repository = ref.watch(walletRepositoryProvider);
  return repository.computeWalletBalance(params.uid, params.walletId);
});