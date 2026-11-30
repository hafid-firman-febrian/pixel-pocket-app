enum BudgetPace {
  none,
  weekly,
  daily;

  static BudgetPace parse(String? value) => values.asNameMap()[value] ?? none;
}
