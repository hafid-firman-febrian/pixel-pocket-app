import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/utils/amount_editing_controller.dart';

void main() {
  test('starts from a formatted amount', () {
    final c = AmountEditingController(amount: 8000000);
    expect(c.text, '8.000.000');
    expect(c.amount, 8000000);
    expect(c.isNegative, isFalse);
  });

  test('starts empty without an amount', () {
    final c = AmountEditingController();
    expect(c.text, '');
    expect(c.amount, 0);
    expect(c.amountOrNull, isNull);
  });

  test('a negative starting amount keeps its sign out of the text', () {
    final c = AmountEditingController(amount: -200000);
    expect(c.text, '200.000');
    expect(c.isNegative, isTrue);
    expect(c.amount, -200000);
  });

  test('setting a negative amount flips the sign', () {
    final c = AmountEditingController(amount: 0)..amount = -500000;
    expect(c.text, '500.000');
    expect(c.amount, -500000);
  });

  test('toggleSign negates the amount and notifies listeners', () {
    final c = AmountEditingController(amount: 500000);
    var notified = 0;
    c.addListener(() => notified++);
    c.toggleSign();
    expect(c.amount, -500000);
    expect(c.text, '500.000');
    expect(notified, 1);
  });

  test('appendThousand adds three zeros', () {
    final c = AmountEditingController(amount: 25)..appendThousand();
    expect(c.text, '25.000');
    expect(c.selection.baseOffset, 6);
  });

  test('appendThousand does nothing while the amount is zero or empty', () {
    final zero = AmountEditingController(amount: 0)..appendThousand();
    expect(zero.text, '0');
    final empty = AmountEditingController()..appendThousand();
    expect(empty.text, '');
  });

  test('appendThousand is rejected past 12 digits', () {
    final c = AmountEditingController(amount: 1000000000)..appendThousand();
    expect(c.text, '1.000.000.000');
  });

  test('setting an amount past 12 digits is rejected', () {
    final c = AmountEditingController(amount: 999999999999)
      ..amount = 1000000000000;
    expect(c.text, '999.999.999.999');
    expect(c.amount, 999999999999);
  });

  test('add bumps the amount and never goes below zero', () {
    final c = AmountEditingController(amount: 10000)..add(5000);
    expect(c.text, '15.000');
    c.add(-20000);
    expect(c.text, '0');
  });

  test('add is rejected past 12 digits', () {
    final c = AmountEditingController(amount: 999999999999)..add(1000);
    expect(c.text, '999.999.999.999');
  });

  test('amountOrNull reads a typed value', () {
    final c = AmountEditingController()..text = '7.500.000';
    expect(c.amountOrNull, 7500000);
  });
}
