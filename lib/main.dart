import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'src/app.dart';
import 'src/features/auth/category_seeder.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    debugPrint('Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized successfully');

    // Deliver newly added default categories (e.g. "Transfer") to existing
    // accounts without waiting for a re-login. Idempotent: only missing
    // defaults are created.
    FirebaseAuth.instance.authStateChanges().first.then((user) {
      if (user == null) return;
      CategorySeeder().seedIfNeeded(user.uid).catchError((Object e) {
        debugPrint('Default category sync skipped: $e');
      });
    });
  } catch (e, stackTrace) {
    // Auth/database cannot work without Firebase. Surface the failure instead
    // of silently running an app where every auth call fails.
    debugPrint('Firebase initialization error: $e');
    debugPrint('Stack trace: $stackTrace');
    runApp(_FirebaseInitErrorApp(message: '$e'));
    return;
  }

  runApp(
    ProviderScope(
      child: Builder(
        builder: (context) {
          FlutterError.onError = (details) {
            debugPrint('FlutterError: ${details.exception}');
            debugPrint('Stack: ${details.stack}');
          };
          return const MunoApp();
        },
      ),
    ),
  );
}

/// Shown when Firebase cannot be initialized (bad config, no network, ...).
class _FirebaseInitErrorApp extends StatelessWidget {
  final String message;
  const _FirebaseInitErrorApp({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF7F4FE),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 56, color: Color(0xFF6B38D4)),
                const SizedBox(height: 16),
                const Text(
                  'Gagal menghubungkan ke server',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1F1B2E)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Periksa koneksi internet lalu buka ulang aplikasi Muno.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF494454)),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF7B7486)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
