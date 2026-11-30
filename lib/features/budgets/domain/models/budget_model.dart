import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';

class BudgetModel {
  final int periodId;
  final int categoryId;
  final double amount;
  final BudgetPace pace;

  const BudgetModel({
    required this.periodId,
    required this.categoryId,
    required this.amount,
    this.pace = BudgetPace.none,
  });
}
