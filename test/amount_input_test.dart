import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muno/src/core/utils/formatters.dart';

void main() {
  group('RupiahInputFormatter', () {
    final formatter = RupiahInputFormatter();

    TextEditingValue edit(String text, [int? cursor]) => TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor ?? text.length),
        );

    test('groups digits with dot thousand separators', () {
      expect(RupiahInputFormatter.group('0'), '0');
      expect(RupiahInputFormatter.group('1250'), '1.250');
      expect(RupiahInputFormatter.group('1250000'), '1.250.000');
    });

    test('formats while typing and keeps the caret at the end', () {
      final result = formatter.formatEditUpdate(edit('125'), edit('1250'));
      expect(result.text, '1.250');
      expect(result.selection.baseOffset, 5);
    });

    test('keeps the caret anchored to the same digit when typing in the middle', () {
      // "1.250" -> insert "3" after the first digit: "13.250" with caret after 3.
      final result = formatter.formatEditUpdate(edit('1.250', 1), edit('13.250', 2));
      expect(result.text, '13.250');
      expect(result.selection.baseOffset, 2);
    });

    test('ignores dots when deleting so the value never contains a dangling dot', () {
      // Backspace removed the dot in "1.250" -> raw "1250".
      final result = formatter.formatEditUpdate(edit('1.250', 2), edit('1250', 1));
      expect(result.text, '1.250');
      expect(result.selection.baseOffset, 1);
    });

    test('returns empty text when all digits are deleted', () {
      final result = formatter.formatEditUpdate(edit('1.250'), edit(''));
      expect(result.text, '');
    });

    test('strips non-digit characters', () {
      final result = formatter.formatEditUpdate(edit(''), edit('12a34'));
      expect(result.text, '1.234');
    });
  });

  testWidgets('centered Rp prefix + intrinsic amount field lays out without overflow', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 52,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Rp'),
                  const SizedBox(width: 6),
                  Flexible(
                    child: IntrinsicWidth(
                      child: TextField(
                        controller: controller,
                        textAlign: TextAlign.center,
                        inputFormatters: [RupiahInputFormatter()],
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          hintText: '0',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Rp'), findsOneWidget);

    // Focus and type a large amount: field grows but stays within the row.
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '1234567890');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(controller.text, '1.234.567.890');
  });
}
