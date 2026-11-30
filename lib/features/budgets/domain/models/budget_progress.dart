class BudgetProgress {
  final int categoryId;
  final String name;
  final String? colorHex;
  final double spent;
  final double? budget;
  final double share;
  final double? pace;

  const BudgetProgress({
    required this.categoryId,
    required this.name,
    this.colorHex,
    required this.spent,
    this.budget,
    this.share = 0,
    this.pace,
  });

  bool get hasBudget => budget != null;

  double? get ratio => budget == null ? null : spent / budget!;

  bool get isOver => budget != null && spent > budget!;

  double get overAmount => isOver ? spent - budget! : 0;
}
