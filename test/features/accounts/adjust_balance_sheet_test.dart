import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_balance.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_model.dart';
import 'package:pixel_pocket/features/accounts/presentation/screens/widgets/adjust_balance_sheet.dart';

Widget _sheet(double balance) => ProviderScope(
  child: MaterialApp(
    home: Scaffold(
      body: AdjustBalanceSheet(
        balance: AccountBalance(
          account: const AccountModel(id: 1, name: 'Cash'),
          balance: balance,
        ),
      ),
    ),
  ),
);

String? _prefix(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration?.prefixText;

void main() {
  testWidgets('previews the difference to the current balance',
      (tester) async {
    await tester.pumpWidget(_sheet(85000));

    expect(find.text('No change'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '60000');
    await tester.pump();
    expect(find.text('Difference: -Rp 25.000'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '90000');
    await tester.pump();
    expect(find.text('Difference: +Rp 5.000'), findsOneWidget);
  });

  testWidgets('a negative balance is prefilled as negative', (tester) async {
    await tester.pumpWidget(_sheet(-200000));

    expect(_prefix(tester), '-Rp ');
    expect(find.text('200.000'), findsOneWidget);
    expect(find.text('No change'), findsOneWidget);
  });

  testWidgets('the sign toggle previews a difference into the negative',
      (tester) async {
    await tester.pumpWidget(_sheet(100000));

    await tester.enterText(find.byType(TextField), '50000');
    await tester.tap(find.text('+/-'));
    await tester.pump();
    expect(find.text('Difference: -Rp 150.000'), findsOneWidget);
  });
}
