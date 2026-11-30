import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/cache/cache_store.dart';
import 'package:pixel_pocket/core/widgets/pixel_card.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_balance.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_model.dart';
import 'package:pixel_pocket/features/accounts/presentation/screens/widgets/accounts_card.dart';
import 'package:pixel_pocket/features/accounts/presentation/states/account_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

AccountBalance _b(
  int id,
  String name,
  double balance, {
  bool archived = false,
}) => AccountBalance(
  account: AccountModel(id: id, name: name, isArchived: archived),
  balance: balance,
);

Future<void> _pump(
  WidgetTester tester,
  List<AccountBalance> items, {
  bool hidden = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountBalancesProvider.overrideWith((ref) async => items),
        balanceHiddenProvider.overrideWith((ref) => hidden),
      ],
      child: const MaterialApp(home: Scaffold(body: AccountsCard())),
    ),
  );
  await tester.pump();
}

Future<void> _pumpCollapsible(
  WidgetTester tester, {
  bool hidden = false,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        accountBalancesProvider.overrideWith(
          (ref) async => [
            _b(1, 'BCA', 92500),
            _b(2, 'Dana', 31000),
            _b(3, 'Old', 5000, archived: true),
          ],
        ),
        balanceHiddenProvider.overrideWith((ref) => hidden),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AccountsCard(collapsible: true)),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('lists active accounts with a total', (tester) async {
    await _pump(tester, [
      _b(1, 'BCA', 92500),
      _b(2, 'Dana', 31000),
      _b(3, 'Old', 5000, archived: true),
    ]);
    expect(find.text('BCA'), findsOneWidget);
    expect(find.text('Dana'), findsOneWidget);
    expect(find.text('Old'), findsNothing);
    expect(find.text('Rp 92.500'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Rp 123.500'), findsOneWidget);
  });

  testWidgets('a negative balance shows a minus sign', (tester) async {
    await _pump(tester, [_b(1, 'Cash', -2000)]);
    expect(find.text('-Rp 2.000'), findsNWidgets(2));
  });

  testWidgets('hidden balances are masked', (tester) async {
    await _pump(tester, [_b(1, 'Cash', -2000)], hidden: true);
    expect(find.text('Rp ******'), findsNWidgets(2));
    expect(find.textContaining('2.000'), findsNothing);
  });

  testWidgets('no accounts offers to add one', (tester) async {
    await _pump(tester, [_b(3, 'Old', 0, archived: true)]);
    expect(find.text('No accounts yet'), findsOneWidget);
    expect(find.text('ADD ACCOUNT'), findsOneWidget);
  });

  group('collapsible', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('starts as one row with the total and the account count', (
      tester,
    ) async {
      await _pumpCollapsible(tester);

      expect(find.text('ACCOUNTS · 2'), findsOneWidget);
      expect(find.text('Rp 123.500'), findsOneWidget);
      expect(find.text('BCA'), findsNothing);
      expect(find.text('Dana'), findsNothing);
    });

    testWidgets('tapping the row opens and closes the list', (tester) async {
      await _pumpCollapsible(tester);

      await tester.tap(find.text('ACCOUNTS · 2'));
      await tester.pump();
      expect(find.text('BCA'), findsOneWidget);
      expect(find.text('Dana'), findsOneWidget);
      expect(find.text('Old'), findsNothing);
      expect(find.text('Rp 123.500'), findsOneWidget);

      await tester.tap(find.text('ACCOUNTS · 2'));
      await tester.pumpAndSettle();
      expect(find.text('BCA'), findsNothing);
    });

    testWidgets('the list folds open and closed', (tester) async {
      await _pumpCollapsible(tester);
      final card = find.byType(PixelCard);
      double height() => tester.getSize(card).height;
      double turns() =>
          tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns;
      Future<void> halfway() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }

      final closed = height();
      expect(turns(), 0);

      await tester.tap(find.text('ACCOUNTS · 2'));
      await halfway();
      final opening = height();
      expect(turns(), 0.5);
      await tester.pumpAndSettle();
      final open = height();
      expect(opening, inExclusiveRange(closed, open));

      await tester.tap(find.text('ACCOUNTS · 2'));
      await halfway();
      expect(find.text('BCA'), findsOneWidget);
      expect(height(), inExclusiveRange(closed, open));

      await tester.pumpAndSettle();
      expect(find.text('BCA'), findsNothing);
      expect(height(), closed);
    });

    testWidgets('remembers whether the list was left open', (tester) async {
      await _pumpCollapsible(tester);
      await tester.tap(find.text('ACCOUNTS · 2'));
      await tester.pump();

      await _pumpCollapsible(tester);
      expect(find.text('BCA'), findsOneWidget);

      await tester.tap(find.text('ACCOUNTS · 2'));
      await tester.pumpAndSettle();
      await _pumpCollapsible(tester);
      expect(find.text('BCA'), findsNothing);
    });

    testWidgets('the total is masked when balances are hidden', (tester) async {
      await _pumpCollapsible(tester, hidden: true);

      expect(find.text('Rp ******'), findsOneWidget);
      expect(find.textContaining('123.500'), findsNothing);
    });
  });
}
