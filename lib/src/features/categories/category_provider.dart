import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'category_repository.dart';

/// Categories state notifier
class CategoriesNotifier extends StateNotifier<AsyncValue<List<Category>>> {
  final CategoryRepository _repository;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  CategoriesNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getCategoriesStream(user.uid).listen(
          (categories) => state = AsyncValue.data(categories),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data([]);
      }
    });
  }

  Future<Category> addCategory({
    required String name,
    required String type,
    required String icon,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw CategoryException('User not logged in');
    
    state = const AsyncValue.loading();
    try {
      final category = await _repository.addCategory(
        uid: user.uid,
        name: name,
        type: type,
        icon: icon,
      );
      return category;
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> updateCategory({
    required String categoryId,
    String? name,
    String? type,
    String? icon,
    bool? isActive,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw CategoryException('User not logged in');
    
    try {
      await _repository.updateCategory(
        uid: user.uid,
        categoryId: categoryId,
        name: name,
        type: type,
        icon: icon,
        isActive: isActive,
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> deleteCategory(String categoryId) async {
    final user = _auth.currentUser;
    if (user == null) throw CategoryException('User not logged in');
    
    try {
      await _repository.deleteCategory(user.uid, categoryId);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }
}

/// Provider for categories state
final categoriesProvider = StateNotifierProvider<CategoriesNotifier, AsyncValue<List<Category>>>((ref) {
  final repository = ref.watch(categoryRepositoryProvider);
  return CategoriesNotifier(repository);
});

/// Provider for active income categories (for transaction forms)
final activeIncomeCategoriesProvider = StateNotifierProvider<ActiveIncomeCategoriesNotifier, AsyncValue<List<Category>>>((ref) {
  final repository = ref.watch(categoryRepositoryProvider);
  return ActiveIncomeCategoriesNotifier(repository);
});

class ActiveIncomeCategoriesNotifier extends StateNotifier<AsyncValue<List<Category>>> {
  final CategoryRepository _repository;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  ActiveIncomeCategoriesNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getActiveIncomeCategoriesStream(user.uid).listen(
          (categories) => state = AsyncValue.data(categories),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data([]);
      }
    });
  }
}

/// Provider for active expense categories (for transaction forms)
final activeExpenseCategoriesProvider = StateNotifierProvider<ActiveExpenseCategoriesNotifier, AsyncValue<List<Category>>>((ref) {
  final repository = ref.watch(categoryRepositoryProvider);
  return ActiveExpenseCategoriesNotifier(repository);
});

class ActiveExpenseCategoriesNotifier extends StateNotifier<AsyncValue<List<Category>>> {
  final CategoryRepository _repository;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  ActiveExpenseCategoriesNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _repository.getActiveExpenseCategoriesStream(user.uid).listen(
          (categories) => state = AsyncValue.data(categories),
          onError: (e, st) => state = AsyncValue.error(e, st),
        );
      } else {
        state = const AsyncValue.data([]);
      }
    });
  }
}