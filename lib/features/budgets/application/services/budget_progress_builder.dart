import 'dart:math';

import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/categories/domain/models/category_model.dart';
import 'package:pixel_pocket/features/dashboard/domain/models/category_summary.dart';

List<BudgetProgress> buildBudgetProgress({
  required List<CategorySummary> expenses,
  required List<BudgetModel> budgets,
  required List<CategoryModel> categories,
  DailyAllowance? allowance,
}) {
  final byCategory = {
    for (final e in expenses)
      if (e.type == 'expense') e.categoryId: e,
  };
  final categoryById = {for (final c in categories) c.id: c};

  final budgeted =
      <BudgetProgress>[
        for (final b in budgets)
          if (categoryById[b.categoryId] case final category?
              when category.isExpense)
            _budgeted(category, b, byCategory[b.categoryId], allowance),
      ]..sort((a, b) {
        final byRatio = b.ratio!.compareTo(a.ratio!);
        return byRatio != 0 ? byRatio : b.spent.compareTo(a.spent);
      });

  final budgetedIds = {for (final i in budgeted) i.categoryId};
  final others = <BudgetProgress>[
    for (final e in byCategory.values)
      if (!budgetedIds.contains(e.categoryId))
        BudgetProgress(
          categoryId: e.categoryId,
          name: e.name,
          colorHex: e.colorHex,
          spent: e.total,
          share: e.percentage,
        ),
  ]..sort((a, b) => b.spent.compareTo(a.spent));

  return [...budgeted, ...others];
}

BudgetProgress _budgeted(
  CategoryModel category,
  BudgetModel budget,
  CategorySummary? expense,
  DailyAllowance? allowance,
) {
  final spent = expense?.total ?? 0;
  return BudgetProgress(
    categoryId: category.id,
    name: category.name,
    colorHex: category.color,
    spent: spent,
    budget: budget.amount,
    share: expense?.percentage ?? 0,
    pace: spent < budget.amount ? _marker(budget.pace, allowance) : null,
  );
}

double? _marker(BudgetPace pace, DailyAllowance? allowance) {
  if (allowance == null || allowance.mode != AllowanceMode.current) return null;
  final days = switch (pace) {
    BudgetPace.none => null,
    BudgetPace.daily => allowance.dayIndex,
    BudgetPace.weekly => min(
      (allowance.dayIndex / 7).ceil() * 7,
      allowance.totalDays,
    ),
  };
  return days == null ? null : days / allowance.totalDays;
}
