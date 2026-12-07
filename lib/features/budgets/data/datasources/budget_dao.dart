import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';

class BudgetDao {
  BudgetDao(this._db);

  final AppDatabase _db;

  Future<List<BudgetModel>> getForPeriod(int periodId) async {
    final rows = await (_db.select(
      _db.budgets,
    )..where((b) => b.periodId.equals(periodId))).get();
    return rows.map(_toModel).toList();
  }

  Future<double?> getSavingsTarget(int periodId) async {
    final row = await (_db.select(
      _db.savingsTargets,
    )..where((s) => s.periodId.equals(periodId))).getSingleOrNull();
    return row?.amount;
  }

  Future<void> replaceForPeriod(
    int periodId,
    Map<int, double> amountsByCategory, {
    Map<int, BudgetPace> paces = const {},
    double? savingsTarget,
  }) async {
    await _db.transaction(() async {
      if (savingsTarget != null) {
        await _deleteSavingsTarget(periodId);
        if (savingsTarget > 0) {
          await _db
              .into(_db.savingsTargets)
              .insert(
                SavingsTargetsCompanion.insert(
                  periodId: Value(periodId),
                  amount: savingsTarget,
                ),
              );
        }
      }
      await _deleteBudgets(periodId);
      for (final entry in amountsByCategory.entries) {
        if (entry.value <= 0) continue;
        await _db
            .into(_db.budgets)
            .insert(
              BudgetsCompanion.insert(
                periodId: periodId,
                categoryId: entry.key,
                amount: entry.value,
                pace: Value((paces[entry.key] ?? BudgetPace.none).name),
              ),
            );
      }
    });
  }

  Future<void> copyFromPreviousPeriod(int newPeriodId) async {
    await _db.transaction(() async {
      final periods = _db.salaryPeriods;
      final target = await (_db.select(
        periods,
      )..where((p) => p.id.equals(newPeriodId))).getSingleOrNull();
      if (target == null) return;

      final previous =
          await (_db.select(periods)
                ..where((p) => p.startDate.isSmallerThanValue(target.startDate))
                ..orderBy([
                  (p) => OrderingTerm.desc(p.startDate),
                  (p) => OrderingTerm.desc(p.id),
                ])
                ..limit(1))
              .getSingleOrNull();
      if (previous == null) return;

      final source = await getForPeriod(previous.id);
      await replaceForPeriod(
        newPeriodId,
        {for (final b in source) b.categoryId: b.amount},
        paces: {for (final b in source) b.categoryId: b.pace},
        savingsTarget: await getSavingsTarget(previous.id) ?? 0,
      );
    });
  }

  Future<void> deleteByPeriod(int periodId) async {
    await _db.transaction(() async {
      await _deleteBudgets(periodId);
      await _deleteSavingsTarget(periodId);
    });
  }

  Future<void> _deleteBudgets(int periodId) async {
    await (_db.delete(
      _db.budgets,
    )..where((b) => b.periodId.equals(periodId))).go();
  }

  Future<void> _deleteSavingsTarget(int periodId) async {
    await (_db.delete(
      _db.savingsTargets,
    )..where((s) => s.periodId.equals(periodId))).go();
  }

  Future<void> deleteByCategory(int categoryId) async {
    await (_db.delete(
      _db.budgets,
    )..where((b) => b.categoryId.equals(categoryId))).go();
  }

  BudgetModel _toModel(Budget row) => BudgetModel(
    periodId: row.periodId,
    categoryId: row.categoryId,
    amount: row.amount,
    pace: BudgetPace.parse(row.pace),
  );
}

final budgetDaoProvider = Provider<BudgetDao>(
  (ref) => BudgetDao(ref.watch(appDatabaseProvider)),
);
