import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_service.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/budget_dao.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/savings_dao.dart';
import 'package:pixel_pocket/features/budgets/data/repositories/budget_repository.dart';
import 'package:pixel_pocket/features/salary_period/application/services/salary_period_service.dart';
import 'package:pixel_pocket/features/salary_period/data/datasources/salary_period_dao.dart';
import 'package:pixel_pocket/features/salary_period/data/repositories/salary_period_repository.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';

void main() {
  late AppDatabase db;
  late BudgetService budgets;
  late SalaryPeriodService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    budgets = BudgetService(BudgetRepository(BudgetDao(db), SavingsDao(db)));
    service = SalaryPeriodService(
      SalaryPeriodRepository(SalaryPeriodDao(db)),
      budgets,
    );
  });
  tearDown(() => db.close());

  Future<Map<int, double>> amounts(int periodId) async => {
    for (final b in await budgets.list(periodId)) b.categoryId: b.amount,
  };

  Future<SalaryPeriodModel> november() => service.create(
    name: 'Nov',
    startDate: '2026-11-25',
    endDate: '2026-12-24',
  );

  test('a new period inherits the budgets of the previous one', () async {
    final nov = await november();
    await budgets.save(nov.id, {1: 900000, 2: 300000});

    final dec = await service.create(
      name: 'Dec',
      startDate: '2026-12-25',
      endDate: '2027-01-24',
    );

    expect(await amounts(dec.id), {1: 900000, 2: 300000});

    await budgets.save(dec.id, {1: 1000000});
    expect(await amounts(nov.id), {1: 900000, 2: 300000});
  });

  test('editing a period does not copy budgets', () async {
    final nov = await november();
    await budgets.save(nov.id, {1: 900000});
    final dec = await service.create(
      name: 'Dec',
      startDate: '2026-12-25',
      endDate: '2027-01-24',
    );
    await budgets.save(dec.id, {});

    await service.update(
      id: dec.id,
      name: 'December',
      startDate: '2026-12-25',
      endDate: '2027-01-24',
    );

    expect(await amounts(dec.id), isEmpty);
  });
}
