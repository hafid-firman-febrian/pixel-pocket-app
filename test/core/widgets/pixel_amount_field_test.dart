import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/utils/amount_editing_controller.dart';
import 'package:pixel_pocket/core/widgets/pixel_amount_field.dart';
import 'package:pixelarticons/pixel.dart';

Future<void> _pump(WidgetTester tester, PixelAmountField field) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: field)));

String? _prefix(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration?.prefixText;

void main() {
  testWidgets('typing is grouped with dots', (tester) async {
    final c = AmountEditingController(amount: 0);
    await _pump(tester, PixelAmountField(controller: c));
    await tester.enterText(find.byType(TextField), '8000000');
    expect(c.text, '8.000.000');
    expect(c.amount, 8000000);
  });

  testWidgets('the 000 button appends three zeros', (tester) async {
    final c = AmountEditingController(amount: 25);
    await _pump(tester, PixelAmountField(controller: c));
    await tester.tap(find.text('000'));
    await tester.pump();
    expect(c.text, '25.000');
  });

  testWidgets('the 000 button does nothing on zero', (tester) async {
    final c = AmountEditingController(amount: 0);
    await _pump(tester, PixelAmountField(controller: c));
    await tester.tap(find.text('000'));
    await tester.pump();
    expect(c.text, '0');
  });

  testWidgets('the sign toggle flips the amount and the prefix',
      (tester) async {
    final c = AmountEditingController(amount: 500000);
    await _pump(tester, PixelAmountField(controller: c, allowNegative: true));
    expect(_prefix(tester), 'Rp ');

    await tester.tap(find.text('+/-'));
    await tester.pump();
    expect(c.amount, -500000);
    expect(_prefix(tester), '-Rp ');

    await tester.tap(find.text('+/-'));
    await tester.pump();
    expect(c.amount, 500000);
    expect(_prefix(tester), 'Rp ');
  });

  testWidgets('a negative amount shows the -Rp prefix', (tester) async {
    final c = AmountEditingController(amount: -200000);
    await _pump(tester, PixelAmountField(controller: c, allowNegative: true));
    expect(_prefix(tester), '-Rp ');
    expect(find.text('200.000'), findsOneWidget);
  });

  testWidgets('there is no sign toggle unless negatives are allowed',
      (tester) async {
    final c = AmountEditingController(amount: 0);
    await _pump(tester, PixelAmountField(controller: c));
    expect(find.text('+/-'), findsNothing);
  });

  testWidgets('the clear button shows only with a non-zero amount',
      (tester) async {
    final c = AmountEditingController(amount: 0);
    await _pump(tester, PixelAmountField(controller: c, showClear: true));
    expect(find.byIcon(Pixel.close), findsNothing);

    await tester.enterText(find.byType(TextField), '15000');
    await tester.pump();
    await tester.tap(find.byIcon(Pixel.close));
    await tester.pump();
    expect(c.text, '0');
    expect(find.byIcon(Pixel.close), findsNothing);
  });
}
