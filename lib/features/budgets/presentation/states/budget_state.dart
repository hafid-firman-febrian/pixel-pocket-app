import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/features/budgets/application/services/allowance_calculator.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_progress_builder.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_service.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';

final budgetsRevisionProvider = StateProvider<int>((ref) => 0);

final budgetsForPeriodProvider = FutureProvider.family<List<BudgetModel>, int>((
  ref,
  periodId,
) {
  ref.watch(budgetsRevisionProvider);
  return ref.watch(budgetServiceProvider).list(periodId);
});

final dailyAllowanceProvider = FutureProvider<DailyAllowance>((ref) async {
  final selection = ref.watch(selectedPeriodProvider);
  final today = ref.watch(todayProvider);
  final periodFuture = ref.watch(effectivePeriodProvider.future);
  final summaryFuture = ref.watch(dashboardSummaryProvider.future);
  return calculateAllowance(
    period: await periodFuture,
    allPeriods: selection is AllPeriods,
    summary: await summaryFuture,
    today: today,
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
