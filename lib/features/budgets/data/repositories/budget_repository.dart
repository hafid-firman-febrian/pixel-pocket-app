import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/budget_dao.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';

class BudgetRepository {
  BudgetRepository(this._dao);

  final BudgetDao _dao;

  Future<List<BudgetModel>> getForPeriod(int periodId) =>
      _dao.getForPeriod(periodId);

  Future<void> replaceForPeriod(
    int periodId,
    Map<int, double> amountsByCategory, {
    Map<int, BudgetPace> paces = const {},
  }) => _dao.replaceForPeriod(periodId, amountsByCategory, paces: paces);

  Future<void> copyFromPreviousPeriod(int newPeriodId) =>
      _dao.copyFromPreviousPeriod(newPeriodId);

  Future<void> deleteByPeriod(int periodId) => _dao.deleteByPeriod(periodId);

  Future<void> deleteByCategory(int categoryId) =>
      _dao.deleteByCategory(categoryId);
}

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(ref.watch(budgetDaoProvider)),
);
