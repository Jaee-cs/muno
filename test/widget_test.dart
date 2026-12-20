// This is a basic Flutter widget test.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/app.dart';
import 'package:muno/src/features/auth/login_screen.dart';

void main() {
  testWidgets('App loads without error', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MunoApp()),
    );
    await tester.pumpAndSettle();
    
    // Awalnya harus menampilkan halaman login.
    // Cek widget-nya, bukan teksnya, supaya tidak bergantung pada bahasa.
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}