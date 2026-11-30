import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/application/services/allowance_calculator.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/dashboard/data/datasources/summary_dao.dart';
import 'package:pixel_pocket/features/dashboard/domain/models/transaction_summary.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';

SalaryPeriodModel _period(String start, String end, {double? salary}) =>
    SalaryPeriodModel(
      id: 1,
      name: 'P',
      startDate: start,
      endDate: end,
      salaryAmount: salary,
    );

TransactionSummary _summary({double income = 0, double expense = 0}) =>
    TransactionSummary(
      totalIncome: income,
      totalExpense: expense,
      balance: income - expense,
      transactionCount: 0,
    );

DailyAllowance _calc({
  SalaryPeriodModel? period,
  double income = 0,
  double expense = 0,
  DateTime? today,
  bool allPeriods = false,
}) => calculateAllowance(
  period: period,
  allPeriods: allPeriods,
  summary: _summary(income: income, expense: expense),
  today: today ?? DateTime(2026, 12, 16),
);

void main() {
  group('basis', () {
    test('uses the salary amount before the salary is recorded', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24', salary: 6000000),
      );
      expect(a.basis, 6000000);
    });

    test('uses recorded income once it passes the salary amount', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24', salary: 6000000),
        income: 6500000,
      );
      expect(a.basis, 6500000);
    });

    test('uses recorded income when there is no salary amount', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24'),
        income: 5000000,
      );
      expect(a.basis, 5000000);
    });

    test(
      'transfers and adjustments change neither basis nor remaining',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final periodId = await db
            .into(db.salaryPeriods)
            .insert(
              SalaryPeriodsCompanion.insert(
                name: 'Nov',
                startDate: '2026-11-25',
                endDate: '2026-12-24',
              ),
            );
        for (final (type, amount) in [
          ('income', 5000000.0),
          ('transfer', 1000000.0),
          ('adjustment', -250000.0),
          ('expense', 100000.0),
        ]) {
          await db
              .into(db.transactions)
              .insert(
                TransactionsCompanion.insert(
                  transactionDate: '2026-12-01',
                  transactionType: type,
                  amount: amount,
                ),
              );
        }

        final a = calculateAllowance(
          period: _period('2026-11-25', '2026-12-24'),
          allPeriods: false,
          summary: await SummaryDao(db).getSummary(periodId),
          today: DateTime(2026, 12, 16),
        );

        expect(a.basis, 5000000);
        expect(a.remaining, 4900000);
      },
    );
  });

  group('current period', () {
    test('splits what is left over the days left, today included', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24'),
        income: 6000000,
        expense: 4830000,
        today: DateTime(2026, 12, 16, 23, 59),
      );
      expect(a.mode, AllowanceMode.current);
      expect(a.income, 6000000);
      expect(a.spent, 4830000);
      expect(a.remaining, 1170000);
      expect(a.daysLeft, 9);
      expect(a.totalDays, 30);
      expect(a.dayIndex, 22);
      expect(a.perDay, 130000);
    });

    test('the last day has one day left', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24'),
        income: 80000,
        today: DateTime(2026, 12, 24),
      );
      expect(a.daysLeft, 1);
      expect(a.dayIndex, 30);
      expect(a.perDay, 80000);
    });

    test('the first day counts the whole period', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24'),
        income: 3000000,
        today: DateTime(2026, 11, 25),
      );
      expect(a.mode, AllowanceMode.current);
      expect(a.daysLeft, 30);
      expect(a.dayIndex, 1);
      expect(a.perDay, 100000);
    });

    test('overspending gives no per day figure', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24', salary: 6000000),
        expense: 6250000,
      );
      expect(a.remaining, -250000);
      expect(a.isOver, isTrue);
      expect(a.perDay, isNull);
    });

    test('nothing left is not overspent', () {
      final a = _calc(
        period: _period('2026-11-25', '2026-12-24'),
        income: 100000,
        expense: 100000,
      );
      expect(a.isOver, isFalse);
      expect(a.perDay, 0);
    });
  });

  group('other periods', () {
    test('a finished period shows the average expense per day', () {
      final a = _calc(
        period: _period('2026-10-01', '2026-10-30'),
        income: 6000000,
        expense: 4500000,
      );
      expect(a.mode, AllowanceMode.past);
      expect(a.perDay, 150000);
      expect(a.dayIndex, 30);
      expect(a.daysLeft, 0);
    });

    test('an upcoming period splits the basis over every day', () {
      final a = _calc(
        period: _period('2027-01-01', '2027-01-30', salary: 6000000),
      );
      expect(a.mode, AllowanceMode.upcoming);
      expect(a.perDay, 200000);
      expect(a.daysLeft, 30);
      expect(a.totalDays, 30);
      expect(a.dayIndex, 0);
    });

    test('no period for today', () {
      final a = _calc(period: null, income: 100, expense: 40);
      expect(a.mode, AllowanceMode.noPeriod);
      expect(a.perDay, isNull);
    });

    test('all periods keeps the totals but has no per day figure', () {
      final a = _calc(
        period: null,
        allPeriods: true,
        income: 100000,
        expense: 40000,
      );
      expect(a.mode, AllowanceMode.allPeriods);
      expect(a.income, 100000);
      expect(a.spent, 40000);
      expect(a.remaining, 60000);
      expect(a.perDay, isNull);
    });
  });
}
