import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/budget_dao.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';

void main() {
  late AppDatabase db;
  late BudgetDao dao;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = BudgetDao(db);
  });
  tearDown(() => db.close());

  Future<int> period(String start, String end) => db
      .into(db.salaryPeriods)
      .insert(
        SalaryPeriodsCompanion.insert(
          name: start,
          startDate: start,
          endDate: end,
        ),
      );

  Future<Map<int, double>> amounts(int periodId) async => {
    for (final b in await dao.getForPeriod(periodId)) b.categoryId: b.amount,
  };

  Future<Map<int, BudgetPace>> paces(int periodId) async => {
    for (final b in await dao.getForPeriod(periodId)) b.categoryId: b.pace,
  };

  test('replaceForPeriod stores budgets for that period only', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    final dec = await period('2026-12-25', '2027-01-24');
    await dao.replaceForPeriod(dec, {1: 100000});

    await dao.replaceForPeriod(nov, {1: 900000, 2: 300000});

    expect(await amounts(nov), {1: 900000, 2: 300000});
    expect(await amounts(dec), {1: 100000});
    expect((await dao.getForPeriod(nov)).map((b) => b.periodId).toSet(), {nov});
  });

  test(
    'replaceForPeriod removes categories that are no longer given',
    () async {
      final nov = await period('2026-11-25', '2026-12-24');
      await dao.replaceForPeriod(nov, {1: 900000, 2: 300000});

      await dao.replaceForPeriod(nov, {1: 950000});

      expect(await amounts(nov), {1: 950000});
    },
  );

  test('replaceForPeriod skips amounts that are not above zero', () async {
    final nov = await period('2026-11-25', '2026-12-24');

    await dao.replaceForPeriod(nov, {1: 0, 2: -5000, 3: 1});

    expect(await amounts(nov), {3: 1});
  });

  test('copyFromPreviousPeriod copies the closest earlier period', () async {
    final oct = await period('2026-10-25', '2026-11-24');
    final nov = await period('2026-11-25', '2026-12-24');
    await dao.replaceForPeriod(oct, {1: 500000});
    await dao.replaceForPeriod(nov, {1: 900000, 2: 300000});
    final dec = await period('2026-12-25', '2027-01-24');

    await dao.copyFromPreviousPeriod(dec);

    expect(await amounts(dec), {1: 900000, 2: 300000});
    expect(await amounts(nov), {1: 900000, 2: 300000});
  });

  test(
    'a period inserted between two periods copies the earlier one',
    () async {
      final oct = await period('2026-10-25', '2026-11-24');
      final dec = await period('2026-12-25', '2027-01-24');
      await dao.replaceForPeriod(oct, {1: 500000});
      await dao.replaceForPeriod(dec, {1: 999000});
      final nov = await period('2026-11-25', '2026-12-24');

      await dao.copyFromPreviousPeriod(nov);

      expect(await amounts(nov), {1: 500000});
    },
  );

  test('does not reach past an earlier period that has no budgets', () async {
    final oct = await period('2026-10-25', '2026-11-24');
    await dao.replaceForPeriod(oct, {1: 500000});
    await period('2026-11-25', '2026-12-24');
    final dec = await period('2026-12-25', '2027-01-24');

    await dao.copyFromPreviousPeriod(dec);

    expect(await dao.getForPeriod(dec), isEmpty);
  });

  test('the first period gets no budgets', () async {
    final later = await period('2026-12-25', '2027-01-24');
    await dao.replaceForPeriod(later, {1: 999000});
    final first = await period('2026-10-25', '2026-11-24');

    await dao.copyFromPreviousPeriod(first);

    expect(await dao.getForPeriod(first), isEmpty);
  });

  test('deleteByPeriod removes only that period', () async {
    await dao.replaceForPeriod(1, {1: 100, 2: 200});
    await dao.replaceForPeriod(2, {1: 300});

    await dao.deleteByPeriod(1);

    expect(await dao.getForPeriod(1), isEmpty);
    expect(await amounts(2), {1: 300});
  });

  test('deleteByCategory removes the category from every period', () async {
    await dao.replaceForPeriod(1, {1: 100, 2: 200});
    await dao.replaceForPeriod(2, {2: 300, 3: 400});

    await dao.deleteByCategory(2);

    expect(await amounts(1), {1: 100});
    expect(await amounts(2), {3: 400});
  });

  test('a budget saved without a pace has none', () async {
    await dao.replaceForPeriod(1, {1: 100});

    expect(await paces(1), {1: BudgetPace.none});
  });

  test('replaceForPeriod stores the pace of each budget', () async {
    await dao.replaceForPeriod(
      1,
      {1: 100, 2: 200, 3: 300},
      paces: {1: BudgetPace.daily, 2: BudgetPace.weekly},
    );

    expect(await paces(1), {
      1: BudgetPace.daily,
      2: BudgetPace.weekly,
      3: BudgetPace.none,
    });
  });

  test('copying to the next period keeps the pace', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    await dao.replaceForPeriod(
      nov,
      {1: 900000, 2: 300000},
      paces: {1: BudgetPace.daily, 2: BudgetPace.weekly},
    );
    final dec = await period('2026-12-25', '2027-01-24');

    await dao.copyFromPreviousPeriod(dec);

    expect(await paces(dec), {1: BudgetPace.daily, 2: BudgetPace.weekly});
  });

  test('an unknown stored pace reads as none', () async {
    await db
        .into(db.budgets)
        .insert(
          BudgetsCompanion.insert(
            periodId: 1,
            categoryId: 1,
            amount: 100,
            pace: const Value('monthly'),
          ),
        );

    expect(await paces(1), {1: BudgetPace.none});
  });

  test('a period has no savings target until one is saved', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    expect(await dao.getSavingsTarget(nov), isNull);

    await dao.replaceForPeriod(nov, {1: 900000}, savingsTarget: 1000000);

    expect(await dao.getSavingsTarget(nov), 1000000);
    expect(await amounts(nov), {1: 900000});
  });

  test('saving an empty target removes it', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    await dao.replaceForPeriod(nov, {}, savingsTarget: 1000000);

    await dao.replaceForPeriod(nov, {1: 900000}, savingsTarget: 0);

    expect(await dao.getSavingsTarget(nov), isNull);
  });

  test('saving budgets without a target keeps the target', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    await dao.replaceForPeriod(nov, {}, savingsTarget: 1000000);

    await dao.replaceForPeriod(nov, {1: 900000});

    expect(await dao.getSavingsTarget(nov), 1000000);
  });

  test('a target belongs to its own period', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    final dec = await period('2026-12-25', '2027-01-24');
    await dao.replaceForPeriod(dec, {}, savingsTarget: 500000);

    await dao.replaceForPeriod(nov, {}, savingsTarget: 1000000);

    expect(await dao.getSavingsTarget(nov), 1000000);
    expect(await dao.getSavingsTarget(dec), 500000);
  });

  test('the next period copies the savings target', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    await dao.replaceForPeriod(nov, {1: 900000}, savingsTarget: 1000000);
    final dec = await period('2026-12-25', '2027-01-24');

    await dao.copyFromPreviousPeriod(dec);

    expect(await dao.getSavingsTarget(dec), 1000000);

    await dao.replaceForPeriod(dec, {1: 900000}, savingsTarget: 1500000);
    expect(await dao.getSavingsTarget(dec), 1500000);
    expect(await dao.getSavingsTarget(nov), 1000000);
  });

  test('a period copied from one without a target gets none', () async {
    final nov = await period('2026-11-25', '2026-12-24');
    await dao.replaceForPeriod(nov, {1: 900000});
    final dec = await period('2026-12-25', '2027-01-24');

    await dao.copyFromPreviousPeriod(dec);

    expect(await dao.getSavingsTarget(dec), isNull);
  });

  test('deleteByPeriod removes the savings target of that period only',
      () async {
    final nov = await period('2026-11-25', '2026-12-24');
    final dec = await period('2026-12-25', '2027-01-24');
    await dao.replaceForPeriod(nov, {1: 900000}, savingsTarget: 1000000);
    await dao.replaceForPeriod(dec, {}, savingsTarget: 500000);

    await dao.deleteByPeriod(nov);

    expect(await dao.getSavingsTarget(nov), isNull);
    expect(await amounts(nov), isEmpty);
    expect(await dao.getSavingsTarget(dec), 500000);
  });
}
