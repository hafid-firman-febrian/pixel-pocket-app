import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/budgets/presentation/screens/widgets/budget_card.dart';
import 'package:pixel_pocket/features/budgets/presentation/screens/widgets/budget_form_sheet.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/screens/widgets/category_transactions_sheet.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';
import 'package:pixel_pocket/features/transactions/application/services/transaction_service.dart';
import 'package:pixel_pocket/features/transactions/domain/models/transaction_filter.dart';
import 'package:pixel_pocket/features/transactions/domain/models/transaction_model.dart';

const _period = SalaryPeriodModel(
  id: 3,
  name: 'November',
  startDate: '2026-11-25',
  endDate: '2026-12-24',
);

const _meal = BudgetProgress(
  categoryId: 1,
  name: 'Meal',
  spent: 648000,
  budget: 900000,
);

const _coffee = BudgetProgress(
  categoryId: 2,
  name: 'Coffee',
  spent: 180000,
  budget: 300000,
  pace: 1 / 3,
);

const _transport = BudgetProgress(
  categoryId: 3,
  name: 'Transport',
  spent: 220000,
  share: 21,
);

class _EmptyTransactions implements TransactionService {
  @override
  Future<List<TransactionModel>> list(TransactionFilter filter) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(
  WidgetTester tester,
  List<BudgetProgress> items, {
  SalaryPeriodModel? period = _period,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        categoriesProvider.overrideWith((ref) async => []),
        dailyAllowanceProvider.overrideWith(
          (ref) async => const DailyAllowance(mode: AllowanceMode.current),
        ),
        budgetsForPeriodProvider.overrideWith((ref, id) async => []),
        savingsTargetProvider.overrideWith((ref, id) async => 0),
        effectivePeriodProvider.overrideWith((ref) async => period),
        transactionServiceProvider.overrideWithValue(_EmptyTransactions()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BudgetCard(items: items, period: period),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

Finder _pace(int id) => find.byKey(ValueKey('budget-pace-$id'));

void main() {
  testWidgets('budgeted categories sit above other spending', (tester) async {
    await _pump(tester, [_meal, _coffee, _transport]);

    expect(find.text('BUDGET'), findsOneWidget);
    expect(find.text('EDIT'), findsOneWidget);
    expect(find.text('SET BUDGET'), findsNothing);
    expect(_top(tester, 'Meal'), lessThan(_top(tester, 'Coffee')));
    expect(_top(tester, 'Coffee'), lessThan(_top(tester, 'OTHER SPENDING')));
    expect(_top(tester, 'OTHER SPENDING'), lessThan(_top(tester, 'Transport')));
    expect(find.text('Rp 648.000 / Rp 900.000'), findsOneWidget);
    expect(find.text('72%'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Rp 220.000'), findsOneWidget);
    expect(find.text('21.0%'), findsOneWidget);
  });

  testWidgets('the pace marker sits where today falls in the period', (
    tester,
  ) async {
    await _pump(tester, [_meal, _coffee]);

    expect(_pace(1), findsNothing);
    final bar = tester.getRect(find.byKey(const ValueKey('budget-bar-2')));
    final fill = tester.getRect(find.byKey(const ValueKey('budget-fill-2')));
    final marker = tester.getRect(_pace(2));
    expect(fill.width / bar.width, closeTo(0.6, 0.01));
    expect((marker.center.dx - bar.left) / bar.width, closeTo(0.333, 0.01));
  });

  testWidgets('going over budget fills the bar and shows the difference', (
    tester,
  ) async {
    await _pump(tester, const [
      BudgetProgress(
        categoryId: 1,
        name: 'Meal',
        colorHex: '#CC7358',
        spent: 1000000,
        budget: 900000,
      ),
    ]);

    final warning = find.text('Over by Rp 100.000');
    expect(warning, findsOneWidget);
    expect(tester.widget<Text>(warning).style?.color, AppColors.expense);
    final bar = tester.getRect(find.byKey(const ValueKey('budget-bar-1')));
    final fill = find.byKey(const ValueKey('budget-fill-1'));
    expect(tester.getRect(fill).width, closeTo(bar.width, 0.01));
    expect(tester.widget<ColoredBox>(fill).color, AppColors.expense);
    expect(_pace(1), findsNothing);
  });

  testWidgets('an almost used budget never reads 100%', (tester) async {
    await _pump(tester, const [
      BudgetProgress(categoryId: 1, name: 'Meal', spent: 999, budget: 1000),
    ]);

    expect(find.text('99%'), findsOneWidget);
  });

  testWidgets('shows three rows per section until expanded', (tester) async {
    await _pump(tester, [
      for (var i = 1; i <= 5; i++)
        BudgetProgress(categoryId: i, name: 'B$i', spent: 1, budget: 10),
      for (var i = 6; i <= 9; i++)
        BudgetProgress(categoryId: i, name: 'O$i', spent: 1),
    ]);

    expect(find.text('B3'), findsOneWidget);
    expect(find.text('B4'), findsNothing);
    expect(find.text('O8'), findsOneWidget);
    expect(find.text('O9'), findsNothing);
    expect(find.text('Show 1 more'), findsOneWidget);

    await tester.tap(find.text('Show 2 more'));
    await tester.pump();

    expect(find.text('B5'), findsOneWidget);
    expect(find.text('O9'), findsNothing);
    expect(find.text('Show less'), findsOneWidget);
  });

  testWidgets('a period without budgets offers to set one above the list', (
    tester,
  ) async {
    await _pump(tester, [_transport]);

    expect(find.text('SET BUDGET'), findsOneWidget);
    expect(find.text('EDIT'), findsNothing);
    expect(find.text('OTHER SPENDING'), findsNothing);
    expect(_top(tester, 'SET BUDGET'), lessThan(_top(tester, 'Transport')));
  });

  testWidgets('an empty period still offers to set a budget', (tester) async {
    await _pump(tester, const []);

    expect(find.text('SET BUDGET'), findsOneWidget);
    expect(find.text('No expenses for this period.'), findsOneWidget);
  });

  testWidgets('all periods lists spending without any budget action', (
    tester,
  ) async {
    await _pump(tester, [_transport], period: null);

    expect(find.text('EXPENSES BY CATEGORY'), findsOneWidget);
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('BUDGET'), findsNothing);
    expect(find.text('EDIT'), findsNothing);
    expect(find.text('SET BUDGET'), findsNothing);
  });

  testWidgets('tapping a row opens the category transactions', (tester) async {
    await _pump(tester, [_meal, _transport]);

    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();

    final sheet = tester.widget<CategoryTransactionsSheet>(
      find.byType(CategoryTransactionsSheet),
    );
    expect(sheet.categoryId, 3);
  });

  testWidgets('EDIT opens the budget sheet for the picked period', (
    tester,
  ) async {
    await _pump(tester, [_meal]);

    await tester.tap(find.text('EDIT'));
    await tester.pumpAndSettle();

    final sheet = tester.widget<BudgetFormSheet>(find.byType(BudgetFormSheet));
    expect(sheet.period.id, 3);
  });

  testWidgets('SET BUDGET opens the budget sheet for the picked period', (
    tester,
  ) async {
    await _pump(tester, [_transport]);

    await tester.tap(find.text('SET BUDGET'));
    await tester.pumpAndSettle();

    final sheet = tester.widget<BudgetFormSheet>(find.byType(BudgetFormSheet));
    expect(sheet.period.id, 3);
  });

  testWidgets('show more and show less fold the extra rows', (tester) async {
    await _pump(tester, [
      for (var i = 1; i <= 5; i++)
        BudgetProgress(categoryId: i, name: 'B$i', spent: 1, budget: 10),
    ]);
    double height() => tester.getSize(find.byType(BudgetCard)).height;
    double turns() =>
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns;
    Future<void> halfway() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
    }

    final closed = height();
    expect(turns(), 0);

    await tester.tap(find.text('Show 2 more'));
    await halfway();
    final opening = height();
    expect(turns(), 0.5);
    await tester.pumpAndSettle();
    final open = height();
    expect(opening, inExclusiveRange(closed, open));

    await tester.tap(find.text('Show less'));
    await halfway();
    expect(find.text('B5'), findsOneWidget);
    expect(height(), inExclusiveRange(closed, open));

    await tester.pumpAndSettle();
    expect(find.text('B5'), findsNothing);
    expect(height(), closed);
    expect(turns(), 0);
  });
}
