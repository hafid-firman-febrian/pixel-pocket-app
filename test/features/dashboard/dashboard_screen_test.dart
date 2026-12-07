import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pixel_pocket/core/cache/cache_store.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_balance.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_model.dart';
import 'package:pixel_pocket/features/accounts/presentation/states/account_state.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';
import 'package:pixel_pocket/features/categories/domain/models/category_model.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/domain/models/category_summary.dart';
import 'package:pixel_pocket/features/dashboard/domain/models/transaction_summary.dart';
import 'package:pixel_pocket/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';
import 'package:pixel_pocket/features/salary_period/presentation/states/salary_period_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _day(int offset) {
  final now = DateTime.now();
  return DateFormat(
    'yyyy-MM-dd',
  ).format(DateTime(now.year, now.month, now.day + offset));
}

void main() {
  late int budgetLoads;
  late bool expensesFail;
  late bool hasBudget;

  setUp(() {
    budgetLoads = 0;
    expensesFail = false;
    hasBudget = true;
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          salaryPeriodProvider.overrideWith(
            (ref) async => [
              SalaryPeriodModel(
                id: 1,
                name: 'This period',
                startDate: _day(-5),
                endDate: _day(4),
              ),
            ],
          ),
          dashboardSummaryProvider.overrideWith(
            (ref) async => const TransactionSummary(
              totalIncome: 1000000,
              totalExpense: 250000,
              balance: 750000,
              transactionCount: 2,
            ),
          ),
          expensesByCategoryProvider.overrideWith((ref) async {
            if (expensesFail) throw Exception('boom');
            return const [
              CategorySummary(
                categoryId: 1,
                name: 'Meal',
                colorHex: '#CC7358',
                type: 'expense',
                total: 250000,
                percentage: 100,
                count: 1,
              ),
            ];
          }),
          recentTransactionsProvider.overrideWith((ref) async => []),
          accountBalancesProvider.overrideWith(
            (ref) async => const [
              AccountBalance(
                account: AccountModel(id: 1, name: 'BCA'),
                balance: 500000,
              ),
            ],
          ),
          categoriesProvider.overrideWith(
            (ref) async => const [
              CategoryModel(id: 1, name: 'Meal', type: 'expense'),
            ],
          ),
          budgetsForPeriodProvider.overrideWith((ref, periodId) async {
            budgetLoads++;
            return [
              if (hasBudget)
                const BudgetModel(periodId: 1, categoryId: 1, amount: 500000),
            ];
          }),
          savingsTargetProvider.overrideWith((ref, periodId) async => 0),
          periodSavingsProvider.overrideWith(
            (ref, period) async => (target: 0.0, saved: 0.0),
          ),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('stacks period, allowance, accounts, budget and recent', (
    tester,
  ) async {
    await pump(tester);

    final order = [
      'PERIOD',
      "TODAY'S ALLOWANCE",
      'ACCOUNTS · 1',
      'BUDGET',
      'RECENT',
    ].map((text) => top(tester, text)).toList();
    expect(order, [...order]..sort());
    expect(find.text('Rp 150.000 / day'), findsOneWidget);
    expect(find.text('Rp 250.000 / Rp 500.000'), findsOneWidget);
    expect(find.text('BCA'), findsNothing);
    expect(find.text('EXPENSES BY CATEGORY'), findsNothing);
    expect(find.textContaining('SPENT'), findsNothing);
  });

  testWidgets('pull to refresh loads the budgets again', (tester) async {
    await pump(tester);
    expect(budgetLoads, 1);

    await tester.fling(find.byType(ListView), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();

    expect(budgetLoads, 2);
  });

  testWidgets('a failing budget section leaves the allowance in place', (
    tester,
  ) async {
    expensesFail = true;
    await pump(tester);

    expect(find.text('Rp 150.000 / day'), findsOneWidget);
    expect(find.text('BUDGET'), findsNothing);

    expensesFail = false;
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();

    expect(find.text('BUDGET'), findsOneWidget);
  });

  testWidgets('SET BUDGET on Home opens the sheet for the current period', (
    tester,
  ) async {
    hasBudget = false;
    await pump(tester);

    await tester.tap(find.text('SET BUDGET'));
    await tester.pumpAndSettle();

    expect(find.text('BUDGET · THIS PERIOD'), findsOneWidget);
    expect(find.text('SAVE BUDGET'), findsOneWidget);
  });
}
