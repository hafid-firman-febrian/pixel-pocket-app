import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/features/budgets/application/services/allowance_calculator.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_progress_builder.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_service.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/transactions/presentation/states/transaction_state.dart';

final budgetsRevisionProvider = StateProvider<int>((ref) => 0);

final budgetsForPeriodProvider = FutureProvider.family<List<BudgetModel>, int>((
  ref,
  periodId,
) {
  ref.watch(budgetsRevisionProvider);
  return ref.watch(budgetServiceProvider).list(periodId);
});

final savingsTargetProvider = FutureProvider.family<double, int>((
  ref,
  periodId,
) async {
  ref.watch(budgetsRevisionProvider);
  return await ref.watch(budgetServiceProvider).savingsTarget(periodId) ?? 0;
});

typedef PeriodRange = ({int id, String start, String end});

final periodSavingsProvider =
    FutureProvider.family<({double target, double saved}), PeriodRange>((
      ref,
      period,
    ) async {
      ref.watch(budgetsRevisionProvider);
      ref.watch(transactionsRevisionProvider);
      final service = ref.watch(budgetServiceProvider);
      final target = await service.savingsTarget(period.id);
      final saved = await service.netTransferToSavings(period.start, period.end);
      return (target: target ?? 0, saved: saved);
    });

final dailyAllowanceProvider = FutureProvider<DailyAllowance>((ref) async {
  final selection = ref.watch(selectedPeriodProvider);
  final today = ref.watch(todayProvider);
  final periodFuture = ref.watch(effectivePeriodProvider.future);
  final summaryFuture = ref.watch(dashboardSummaryProvider.future);
  final period = await periodFuture;
  final savings = period == null
      ? (target: 0.0, saved: 0.0)
      : await ref.watch(
          periodSavingsProvider((
            id: period.id,
            start: period.startDate,
            end: period.endDate,
          )).future,
        );
  return calculateAllowance(
    period: period,
    allPeriods: selection is AllPeriods,
    summary: await summaryFuture,
    today: today,
    savingsTarget: savings.target,
    savedNet: savings.saved,
  );
});

final budgetProgressProvider = FutureProvider<List<BudgetProgress>>((
  ref,
) async {
  final periodFuture = ref.watch(effectivePeriodProvider.future);
  final expensesFuture = ref.watch(expensesByCategoryProvider.future);
  final categoriesFuture = ref.watch(categoriesProvider.future);
  final allowanceFuture = ref.watch(dailyAllowanceProvider.future);
  ref.watch(budgetsRevisionProvider);

  final period = await periodFuture;
  final budgets = period == null
      ? const <BudgetModel>[]
      : await ref.watch(budgetsForPeriodProvider(period.id).future);
  return buildBudgetProgress(
    expenses: await expensesFuture,
    budgets: budgets,
    categories: await categoriesFuture,
    allowance: await allowanceFuture,
  );
});
