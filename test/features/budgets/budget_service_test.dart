import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_service.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/budget_dao.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/savings_dao.dart';
import 'package:pixel_pocket/features/budgets/data/repositories/budget_repository.dart';

void main() {
  late AppDatabase db;
  late BudgetService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = BudgetService(BudgetRepository(BudgetDao(db), SavingsDao(db)));
  });
  tearDown(() => db.close());

  Future<Map<int, double>> amounts(int periodId) async => {
    for (final b in await service.list(periodId)) b.categoryId: b.amount,
  };

  test('saves, copies to the next period and deletes', () async {
    final nov = await db
        .into(db.salaryPeriods)
        .insert(
          SalaryPeriodsCompanion.insert(
            name: 'Nov',
            startDate: '2026-11-25',
            endDate: '2026-12-24',
          ),
        );
    final dec = await db
        .into(db.salaryPeriods)
        .insert(
          SalaryPeriodsCompanion.insert(
            name: 'Dec',
            startDate: '2026-12-25',
            endDate: '2027-01-24',
          ),
        );

    await service.save(nov, {1: 900000, 2: 300000});
    await service.copyFromPreviousPeriod(dec);
    expect(await amounts(dec), {1: 900000, 2: 300000});

    await service.deleteByCategory(2);
    expect(await amounts(nov), {1: 900000});
    expect(await amounts(dec), {1: 900000});

    await service.deleteByPeriod(nov);
    expect(await amounts(nov), isEmpty);
    expect(await amounts(dec), {1: 900000});
  });

  test('saves the savings target and reads the net transfer to savings',
      () async {
    final nov = await db
        .into(db.salaryPeriods)
        .insert(
          SalaryPeriodsCompanion.insert(
            name: 'Nov',
            startDate: '2026-11-25',
            endDate: '2026-12-24',
          ),
        );
    final bca = await db
        .into(db.accounts)
        .insert(AccountsCompanion.insert(name: 'BCA'));
    final jago = await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(name: 'Jago', isSavings: const Value(true)),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            transactionDate: '2026-12-01',
            transactionType: 'transfer',
            amount: 600000,
            accountId: Value(bca),
            toAccountId: Value(jago),
          ),
        );

    await service.save(nov, {1: 900000}, savingsTarget: 1000000);

    expect(await service.savingsTarget(nov), 1000000);
    expect(
      await service.netTransferToSavings('2026-11-25', '2026-12-24'),
      600000,
    );
  });
}
