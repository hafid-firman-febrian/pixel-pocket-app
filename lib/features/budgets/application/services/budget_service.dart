import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/features/budgets/data/repositories/budget_repository.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';

class BudgetService {
  BudgetService(this._repo);

  final BudgetRepository _repo;

  Future<List<BudgetModel>> list(int periodId) => _repo.getForPeriod(periodId);

  Future<void> save(
    int periodId,
    Map<int, double> amountsByCategory, {
    Map<int, BudgetPace> paces = const {},
    double? savingsTarget,
  }) => _repo.replaceForPeriod(
    periodId,
    amountsByCategory,
    paces: paces,
    savingsTarget: savingsTarget,
  );

  Future<double?> savingsTarget(int periodId) =>
      _repo.getSavingsTarget(periodId);

  Future<double> netTransferToSavings(String startDate, String endDate) =>
      _repo.netTransferToSavings(startDate, endDate);

  Future<void> copyFromPreviousPeriod(int newPeriodId) =>
      _repo.copyFromPreviousPeriod(newPeriodId);

  Future<void> deleteByPeriod(int periodId) => _repo.deleteByPeriod(periodId);

  Future<void> deleteByCategory(int categoryId) =>
      _repo.deleteByCategory(categoryId);
}

final budgetServiceProvider = Provider<BudgetService>(
  (ref) => BudgetService(ref.watch(budgetRepositoryProvider)),
);
