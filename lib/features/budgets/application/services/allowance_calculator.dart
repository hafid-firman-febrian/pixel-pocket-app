import 'dart:math';

import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/dashboard/domain/models/transaction_summary.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';

DailyAllowance calculateAllowance({
  required SalaryPeriodModel? period,
  required bool allPeriods,
  required TransactionSummary summary,
  required DateTime today,
  double savingsTarget = 0,
  double savedNet = 0,
}) {
  final income = summary.totalIncome;
  final spent = summary.totalExpense;

  if (period == null) {
    return DailyAllowance(
      mode: allPeriods ? AllowanceMode.allPeriods : AllowanceMode.noPeriod,
      basis: income,
      income: income,
      spent: spent,
      remaining: income - spent,
    );
  }

  final start = _day(DateTime.parse(period.startDate));
  final end = _day(DateTime.parse(period.endDate));
  final now = _day(today);
  final totalDays = max(1, end.difference(start).inDays + 1);
  final basis = max(period.salaryAmount ?? 0, income).toDouble();
  final savings = [savingsTarget, savedNet, 0.0].reduce(max);
  final remaining = basis - savings - spent;

  final (mode, daysLeft, dayIndex, perDay) = switch (now) {
    _ when now.isAfter(end) => (
      AllowanceMode.past,
      0,
      totalDays,
      spent / totalDays,
    ),
    _ when now.isBefore(start) => (
      AllowanceMode.upcoming,
      totalDays,
      0,
      basis - savings < 0 ? null : (basis - savings) / totalDays,
    ),
    _ => (
      AllowanceMode.current,
      end.difference(now).inDays + 1,
      now.difference(start).inDays + 1,
      remaining < 0 ? null : remaining / (end.difference(now).inDays + 1),
    ),
  };

  return DailyAllowance(
    mode: mode,
    basis: basis,
    income: income,
    spent: spent,
    remaining: remaining,
    daysLeft: daysLeft,
    totalDays: totalDays,
    dayIndex: dayIndex,
    perDay: perDay,
    savingsTarget: savingsTarget,
    savedNet: savedNet,
  );
}

DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);
