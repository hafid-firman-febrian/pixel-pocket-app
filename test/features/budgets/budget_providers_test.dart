import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pixel_pocket/core/cache/cache_store.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/accounts/presentation/controllers/account_controller.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/budgets/presentation/controllers/budget_controller.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';
import 'package:pixel_pocket/features/categories/presentation/controllers/category_controller.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/salary_period/presentation/controllers/salary_period_controller.dart';
import 'package:pixel_pocket/features/salary_period/presentation/states/salary_period_state.dart';
import 'package:pixel_pocket/features/transactions/presentation/controllers/transaction_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _day(int offset) {
  final now = DateTime.now();
  return DateFormat(
    'yyyy-MM-dd',
  ).format(DateTime(now.year, now.month, now.day + offset));
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int currentId;
  const meal = 1;
  const coffee = 2;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    for (final (id, name) in [(meal, 'Meal'), (coffee, 'Coffee')]) {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: Value(id),
              name: name,
              type: 'expense',
            ),
          );
    }
    currentId = await db
        .into(db.salaryPeriods)
        .insert(
          SalaryPeriodsCompanion.insert(
            name: 'Now',
            startDate: _day(-5),
            endDate: _day(4),
            salaryAmount: const Value(1000000),
          ),
        );
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    container.listen(transactionsControllerProvider, (_, _) {});
    container.listen(dailyAllowanceProvider, (_, _) {});
    container.listen(budgetProgressProvider, (_, _) {});
    await container.read(transactionsControllerProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<DailyAllowance> allowance() =>
      container.read(dailyAllowanceProvider.future);

  Future<List<BudgetProgress>> progress() =>
      container.read(budgetProgressProvider.future);

  Future<void> spend(int categoryId, double amount) async {
    final ok = await container
        .read(transactionsControllerProvider.notifier)
        .create(
          transactionDate: _day(0),
          transactionType: 'expense',
          amount: amount,
          categoryId: categoryId,
        );
    expect(ok, isTrue);
  }

  test('the allowance follows the period filter', () async {
    final current = await allowance();
    expect(current.mode, AllowanceMode.current);
    expect(current.daysLeft, 5);
    expect(current.perDay, 200000);

    container.read(selectedPeriodProvider.notifier).state = const AllPeriods();

    expect((await allowance()).mode, AllowanceMode.allPeriods);
  });

  test('no period covering today means there is no allowance period', () async {
    await db.delete(db.salaryPeriods).go();
    container.invalidate(salaryPeriodProvider);

    expect((await allowance()).mode, AllowanceMode.noPeriod);
    expect(await progress(), isEmpty);
  });

  test('a new transaction updates the allowance and the progress', () async {
    expect((await allowance()).spent, 0);

    await spend(meal, 250000);

    final after = await allowance();
    expect(after.spent, 250000);
    expect(after.perDay, 150000);
    expect((await progress()).single.spent, 250000);
  });

  test(
    'adding a budget leaves the allowance alone and refreshes progress',
    () async {
      await spend(meal, 100000);
      final before = (await allowance()).perDay;
      expect((await progress()).single.budget, isNull);

      await container
          .read(budgetControllerProvider)
          .saveForPeriod(
            currentId,
            {meal: 400000},
            paces: {meal: BudgetPace.daily},
          );

      final item = (await progress()).single;
      expect(item.budget, 400000);
      expect(item.ratio, 0.25);
      expect(item.pace, closeTo(0.6, 0.0001));
      expect((await allowance()).perDay, before);
    },
  );

  test('creating a period copies budgets and refreshes them', () async {
    await container.read(budgetControllerProvider).saveForPeriod(currentId, {
      meal: 400000,
    });

    await container
        .read(salaryPeriodControllerProvider)
        .create(name: 'Next', startDate: _day(5), endDate: _day(34));
    final next = (await container.read(
      salaryPeriodProvider.future,
    )).firstWhere((p) => p.name == 'Next');
    container.read(selectedPeriodProvider.notifier).state = SpecificPeriod(
      next,
    );

    final item = (await progress()).single;
    expect(item.budget, 400000);
    expect(item.pace, isNull);
  });

  test('creating a period refreshes already loaded budget lists', () async {
    final nextId = currentId + 1;
    container.listen(budgetsForPeriodProvider(nextId), (_, _) {});
    await container.read(budgetControllerProvider).saveForPeriod(currentId, {
      meal: 400000,
    });
    expect(
      await container.read(budgetsForPeriodProvider(nextId).future),
      isEmpty,
    );

    await container
        .read(salaryPeriodControllerProvider)
        .create(name: 'Next', startDate: _day(5), endDate: _day(34));

    expect(
      await container.read(budgetsForPeriodProvider(nextId).future),
      hasLength(1),
    );
  });

  test('deleting a period refreshes the progress', () async {
    await container.read(budgetControllerProvider).saveForPeriod(currentId, {
      meal: 400000,
    });
    expect(await progress(), hasLength(1));

    await container.read(salaryPeriodControllerProvider).delete(currentId);

    expect(await progress(), isEmpty);
  });

  test('deleting a category refreshes the progress', () async {
    await container.read(budgetControllerProvider).saveForPeriod(currentId, {
      meal: 400000,
      coffee: 100000,
    });
    expect(await progress(), hasLength(2));

    await container.read(categoryControllerProvider).delete(coffee);

    expect((await progress()).map((p) => p.name), ['Meal']);
    expect(
      await container.read(budgetsForPeriodProvider(currentId).future),
      hasLength(1),
    );
  });

  test('editing the picked period updates the allowance basis', () async {
    final picked = (await container.read(salaryPeriodProvider.future)).single;
    container.read(selectedPeriodProvider.notifier).state = SpecificPeriod(
      picked,
    );
    expect((await allowance()).basis, 1000000);

    await container
        .read(salaryPeriodControllerProvider)
        .update(
          id: currentId,
          name: 'Now',
          startDate: picked.startDate,
          endDate: picked.endDate,
          salaryAmount: 2000000,
        );

    expect((await allowance()).basis, 2000000);
  });

  test('the allowance moves on once the day changes', () async {
    var now = DateTime.parse(_day(0));
    final own = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayProvider.overrideWith((ref) => now),
      ],
    );
    addTearDown(own.dispose);
    own.listen(dailyAllowanceProvider, (_, _) {});
    expect((await own.read(dailyAllowanceProvider.future)).daysLeft, 5);

    now = DateTime.parse(_day(1));
    own.invalidate(todayProvider);

    final next = await own.read(dailyAllowanceProvider.future);
    expect(next.daysLeft, 4);
    expect(next.perDay, 250000);
  });

  group('savings', () {
    late int bca;
    late int jago;

    setUp(() async {
      final accounts = container.read(accountControllerProvider);
      await accounts.create(name: 'BCA', openingBalance: 0);
      await accounts.create(name: 'Jago', openingBalance: 0);
      final rows = await db.select(db.accounts).get();
      bca = rows.firstWhere((a) => a.name == 'BCA').id;
      jago = rows.firstWhere((a) => a.name == 'Jago').id;
    });

    Future<void> transfer(int from, int to, double amount) async {
      final ok = await container
          .read(transactionsControllerProvider.notifier)
          .createTransfer(
            transactionDate: _day(0),
            amount: amount,
            fromAccountId: from,
            toAccountId: to,
          );
      expect(ok, isTrue);
    }

    Future<void> markSavings(int id, String name) => container
        .read(accountControllerProvider)
        .update(id: id, name: name, openingBalance: 0, isSavings: true);

    test('saving a target lowers the allowance', () async {
      expect((await allowance()).perDay, 200000);

      await container
          .read(budgetControllerProvider)
          .saveForPeriod(currentId, const {}, savingsTarget: 500000);

      final after = await allowance();
      expect(after.savingsTarget, 500000);
      expect(after.perDay, 100000);
    });

    test('a transfer to a savings account lowers the allowance', () async {
      await markSavings(jago, 'Jago');
      expect((await allowance()).perDay, 200000);

      await transfer(bca, jago, 250000);

      final after = await allowance();
      expect(after.savedNet, 250000);
      expect(after.perDay, 150000);
    });

    test('marking an account as savings counts its transfers', () async {
      await transfer(bca, jago, 250000);
      expect((await allowance()).perDay, 200000);

      await markSavings(jago, 'Jago');

      expect((await allowance()).perDay, 150000);
    });
  });
}
