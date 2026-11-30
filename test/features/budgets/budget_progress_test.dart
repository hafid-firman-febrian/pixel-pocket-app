import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_progress_builder.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/categories/domain/models/category_model.dart';
import 'package:pixel_pocket/features/dashboard/domain/models/category_summary.dart';

const _categories = [
  CategoryModel(id: 1, name: 'Meal', color: '#CC7358', type: 'expense'),
  CategoryModel(id: 2, name: 'Coffee', color: '#8B6355', type: 'expense'),
  CategoryModel(id: 3, name: 'Transport', color: '#4A7C8C', type: 'expense'),
  CategoryModel(id: 4, name: 'Selfcare', color: '#A0856C', type: 'expense'),
  CategoryModel(id: 5, name: 'Salary', color: '#6B8C5F', type: 'income'),
];

CategorySummary _spent(int id, double total, {double percentage = 0}) =>
    CategorySummary(
      categoryId: id,
      name: _categories.firstWhere((c) => c.id == id).name,
      colorHex: _categories.firstWhere((c) => c.id == id).color,
      type: _categories.firstWhere((c) => c.id == id).type,
      total: total,
      percentage: percentage,
      count: 1,
    );

BudgetModel _budget(
  int categoryId,
  double amount, [
  BudgetPace pace = BudgetPace.daily,
]) => BudgetModel(
  periodId: 1,
  categoryId: categoryId,
  amount: amount,
  pace: pace,
);

DailyAllowance _onDay(
  int day, {
  int totalDays = 30,
  AllowanceMode mode = AllowanceMode.current,
}) => DailyAllowance(mode: mode, dayIndex: day, totalDays: totalDays);

List<BudgetProgress> _build({
  List<CategorySummary> expenses = const [],
  List<BudgetModel> budgets = const [],
  DailyAllowance? allowance,
}) => buildBudgetProgress(
  expenses: expenses,
  budgets: budgets,
  categories: _categories,
  allowance: allowance,
);

void main() {
  test('budgeted categories come first, most used on top', () {
    final items = _build(
      expenses: [
        _spent(3, 900000, percentage: 45),
        _spent(2, 123000),
        _spent(1, 648000),
      ],
      budgets: [_budget(2, 300000), _budget(1, 900000)],
    );

    expect(items.map((i) => i.name), ['Meal', 'Coffee', 'Transport']);
    expect(items[0].ratio, closeTo(0.72, 0.0001));
    expect(items[1].ratio, closeTo(0.41, 0.0001));
    expect(items[2].budget, isNull);
    expect(items[2].ratio, isNull);
    expect(items[2].share, 45);
  });

  test('categories without a budget are ordered by amount', () {
    final items = _build(expenses: [_spent(4, 10), _spent(3, 500)]);

    expect(items.map((i) => i.name), ['Transport', 'Selfcare']);
  });

  test('a budget with no spending yet still shows up', () {
    final items = _build(budgets: [_budget(2, 300000)]);

    expect(items.single.name, 'Coffee');
    expect(items.single.colorHex, '#8B6355');
    expect(items.single.spent, 0);
    expect(items.single.ratio, 0);
    expect(items.single.overAmount, 0);
  });

  test('going over the budget reports the difference and drops the pace', () {
    final item = _build(
      expenses: [_spent(1, 1000000)],
      budgets: [_budget(1, 900000)],
      allowance: _onDay(10),
    ).single;

    expect(item.isOver, isTrue);
    expect(item.overAmount, 100000);
    expect(item.pace, isNull);
  });

  test('a fully used budget is not over but has no pace', () {
    final item = _build(
      expenses: [_spent(1, 900000)],
      budgets: [_budget(1, 900000, BudgetPace.weekly)],
      allowance: _onDay(10),
    ).single;

    expect(item.isOver, isFalse);
    expect(item.overAmount, 0);
    expect(item.pace, isNull);
  });

  test('a budget with no pace has no marker', () {
    final item = _build(
      expenses: [_spent(2, 300000)],
      budgets: [_budget(2, 400000, BudgetPace.none)],
      allowance: _onDay(5),
    ).single;

    expect(item.ratio, 0.75);
    expect(item.pace, isNull);
  });

  test('a daily pace marks today', () {
    final item = _build(
      expenses: [_spent(1, 540000)],
      budgets: [_budget(1, 900000)],
      allowance: _onDay(10),
    ).single;

    expect(item.ratio, closeTo(0.6, 0.0001));
    expect(item.pace, closeTo(0.333, 0.001));
  });

  test('a weekly pace marks the end of the running week', () {
    double? weeklyOn(int day, {int totalDays = 30}) => _build(
      budgets: [_budget(1, 900000, BudgetPace.weekly)],
      allowance: _onDay(day, totalDays: totalDays),
    ).single.pace;

    expect(weeklyOn(1), closeTo(0.2333, 0.001));
    expect(weeklyOn(5), closeTo(0.2333, 0.001));
    expect(weeklyOn(7), closeTo(0.2333, 0.001));
    expect(weeklyOn(8), closeTo(0.4667, 0.001));
    expect(weeklyOn(10), closeTo(0.4667, 0.001));
    expect(weeklyOn(28), closeTo(0.9333, 0.001));
    expect(weeklyOn(29), 1);
    expect(weeklyOn(31, totalDays: 31), 1);
  });

  test('each budget keeps its own pace', () {
    final items = _build(
      budgets: [
        _budget(1, 900000),
        _budget(2, 300000, BudgetPace.weekly),
        _budget(4, 200000, BudgetPace.none),
      ],
      allowance: _onDay(10),
    );

    final byName = {for (final i in items) i.name: i.pace};
    expect(byName['Meal'], closeTo(0.3333, 0.001));
    expect(byName['Coffee'], closeTo(0.4667, 0.001));
    expect(byName['Selfcare'], isNull);
  });

  test('no marker outside the current period or without a budget', () {
    for (final mode in [AllowanceMode.past, AllowanceMode.upcoming]) {
      final item = _build(
        budgets: [_budget(1, 900000)],
        allowance: _onDay(10, mode: mode),
      ).single;
      expect(item.pace, isNull, reason: '$mode');
    }
    expect(_build(budgets: [_budget(1, 900000)]).single.pace, isNull);

    final unbudgeted = _build(
      expenses: [_spent(3, 10)],
      allowance: _onDay(10),
    ).single;
    expect(unbudgeted.pace, isNull);
  });

  test('ignores income categories and budgets of unknown categories', () {
    final items = _build(
      expenses: [_spent(5, 5000000)],
      budgets: [_budget(5, 100), _budget(99, 100)],
    );

    expect(items, isEmpty);
  });
}
