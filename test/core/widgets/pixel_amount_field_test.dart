import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/utils/amount_editing_controller.dart';
import 'package:pixel_pocket/core/widgets/pixel_amount_field.dart';
import 'package:pixelarticons/pixel.dart';

Future<void> _pump(WidgetTester tester, PixelAmountField field) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: field)));

Future<void> _focus(WidgetTester tester) async {
  await tester.showKeyboard(find.byType(TextField));
  await tester.pump();
}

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
    await _focus(tester);
    await tester.tap(find.text('000'));
    await tester.pump();
    expect(c.text, '25.000');
  });

  testWidgets('the 000 button does nothing on zero', (tester) async {
    final c = AmountEditingController(amount: 0);
    await _pump(tester, PixelAmountField(controller: c));
    await _focus(tester);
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

  testWidgets('the 000 button is hidden while the field is not being edited',
      (tester) async {
    for (final amount in [null, 25.0]) {
      final c = AmountEditingController(amount: amount);
      await _pump(
        tester,
        PixelAmountField(key: ValueKey(amount), controller: c),
      );

      expect(find.text('000'), findsNothing, reason: '$amount');
    }
  });

  testWidgets('the 000 button follows the focus of its own field',
      (tester) async {
    final first = AmountEditingController(amount: 1);
    final second = AmountEditingController(amount: 2);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              PixelAmountField(
                key: const ValueKey('first'),
                controller: first,
              ),
              PixelAmountField(
                key: const ValueKey('second'),
                controller: second,
              ),
            ],
          ),
        ),
      ),
    );
    Finder button(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.text('000'),
    );
    Future<void> edit(String key) async {
      await tester.tap(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(TextField),
        ),
      );
      await tester.pump();
    }

    await edit('first');
    expect(button('first'), findsOneWidget);
    expect(button('second'), findsNothing);

    await edit('second');
    expect(button('first'), findsNothing);
    expect(button('second'), findsOneWidget);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(find.text('000'), findsNothing);
  });

  testWidgets('tapping 000 keeps the field in editing', (tester) async {
    final c = AmountEditingController(amount: 25);
    await _pump(tester, PixelAmountField(controller: c));
    await _focus(tester);

    await tester.tap(find.text('000'));
    await tester.pump();
    await tester.tap(find.text('000'));
    await tester.pump();

    expect(c.text, '25.000.000');
    expect(find.text('000'), findsOneWidget);
  });

  testWidgets('the field keeps its height when editing starts',
      (tester) async {
    for (final showClear in [false, true]) {
      final c = AmountEditingController();
      await _pump(
        tester,
        PixelAmountField(
          key: ValueKey(showClear),
          controller: c,
          showClear: showClear,
        ),
      );
      final before = tester.getSize(find.byType(TextField)).height;

      await _focus(tester);

      expect(tester.getSize(find.byType(TextField)).height, before);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
    }
  });
}
