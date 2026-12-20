import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'core/core.dart';

/// Main app widget
class MunoApp extends ConsumerWidget {
  const MunoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(materialThemeModeProvider);
    final locale = ref.watch(localeProvider);
    final lightTheme = ref.watch(lightThemeProvider);
    final darkTheme = ref.watch(darkThemeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Muno',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: localizationsDelegates,
      supportedLocales: supportedLocales,
      routerConfig: router,
    );
  }
}

/// Router provider with all routes and auth guard.
///
/// Only the four tab roots live inside the [StatefulShellRoute] so the bottom
/// navigation is visible. Detail/form pages are top-level routes so they open
/// full-screen (with a back button and no bottom navigation), matching the
/// reference design.
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final user = authState.valueOrNull;
      final isLoggedIn = user != null;
      // Use the live Firebase user for emailVerified (stream user can be stale).
      bool? liveVerified;
      try {
        liveVerified = FirebaseAuth.instance.currentUser?.emailVerified;
      } catch (_) {
        liveVerified = null;
      }
      final isPasswordUser = isLoggedIn &&
          user.providerData.any((p) => p.providerId == 'password');
      final needsVerification = isLoggedIn &&
          isPasswordUser &&
          !(liveVerified ?? user.emailVerified);

      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/login' || loc == '/register' || loc == '/forgot-password';
      final isVerifyRoute = loc == '/verify-email';

      if (!isLoggedIn && !isAuthRoute && !isVerifyRoute) return '/login';
      if (!isLoggedIn && isVerifyRoute) return '/login';
      if (needsVerification && !isVerifyRoute) return '/verify-email';
      if (isLoggedIn && !needsVerification && (isAuthRoute || isVerifyRoute)) return '/home';
      return null;
    },
    routes: [
      // ---- Auth (no auth required) ----
      GoRoute(path: '/login', name: 'login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', name: 'register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', name: 'forgotPassword', builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: '/verify-email', name: 'verifyEmail', builder: (context, state) => const VerifyEmailScreen()),

      // ---- Full-screen detail / form pages ----
      GoRoute(
        path: '/new-transaction',
        name: 'addTransaction',
        builder: (context, state) => const AddTransactionScreen(),
      ),
      GoRoute(
        path: '/transaction/:id',
        name: 'transactionDetail',
        builder: (context, state) => TransactionDetailScreen(transactionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/transaction/:id/edit',
        name: 'editTransaction',
        builder: (context, state) => EditTransactionScreen(transactionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/account',
        name: 'account',
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: '/wallets',
        name: 'wallets',
        builder: (context, state) => const WalletsScreen(),
      ),
      GoRoute(
        path: '/wallets/add',
        name: 'addWallet',
        builder: (context, state) => const AddEditWalletScreen(),
      ),
      GoRoute(
        path: '/wallets/:id/edit',
        name: 'editWallet',
        builder: (context, state) => AddEditWalletScreen(walletId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/categories',
        name: 'categories',
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/categories/add',
        name: 'addCategory',
        builder: (context, state) => const AddEditCategoryScreen(),
      ),
      GoRoute(
        path: '/categories/:id/edit',
        name: 'editCategory',
        builder: (context, state) => AddEditCategoryScreen(categoryId: state.pathParameters['id']),
      ),

      // ---- Tab shell ----
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => MainScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', name: 'home', builder: (context, state) => const DashboardScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/transactions', name: 'transactions', builder: (context, state) => const TransactionsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/statistics', name: 'statistics', builder: (context, state) => const StatisticsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', name: 'profile', builder: (context, state) => const ProfileScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Auth state provider
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Main scaffold: hosts the tab shell with the reference bottom navigation and
/// the docked centre action button.
class MainScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffold({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final l10n = AppLocalizations.of(context);
    final index = navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: c.background,
      extendBody: true,
      body: navigationShell,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: c.gradient,
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: c.blue.withValues(alpha: c.isDark ? 0.5 : 0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/new-transaction'),
            child: const Icon(Icons.add_rounded, size: 28, color: Colors.white),
          ),
        ),
      ),
      bottomNavigationBar: MunoBottomNav(
        currentIndex: index,
        onSelect: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        items: [
          MunoNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: l10n.navHome),
          MunoNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: l10n.navTransactions),
          MunoNavItem(icon: Icons.query_stats_outlined, activeIcon: Icons.query_stats_rounded, label: l10n.navStats),
          MunoNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: l10n.navProfile),
        ],
      ),
    );
  }
}
