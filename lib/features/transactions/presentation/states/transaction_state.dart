import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';
import 'package:pixel_pocket/features/transactions/application/services/transaction_service.dart';
import 'package:pixel_pocket/features/transactions/domain/models/transaction_filter.dart';

enum RangeUnit { day, week, month, year, all }

class RangeFilter {
  const RangeFilter({
    required this.unit,
    required this.anchor,
    this.salaryPeriod,
  });

  final RangeUnit unit;
  final DateTime anchor;

  final SalaryPeriodModel? salaryPeriod;

  bool get isSalaryPeriod => salaryPeriod != null;

  factory RangeFilter.now(RangeUnit unit) {
    final now = DateTime.now();
    return RangeFilter(
      unit: unit,
      anchor: DateTime(now.year, now.month, now.day),
    );
  }

  factory RangeFilter.period(SalaryPeriodModel period) => RangeFilter(
    unit: RangeUnit.all,
    anchor: DateTime(2000),
    salaryPeriod: period,
  );

  TransactionFilter toFilter({required int page, required int limit}) {
    if (salaryPeriod != null) {
      return TransactionFilter(
        salaryPeriodId: salaryPeriod!.id,
        page: page,
        limit: limit,
      );
    }
    if (unit == RangeUnit.all) {
      return TransactionFilter(page: page, limit: limit);
    }
    final (start, end) = bounds;
    return TransactionFilter(
      filter: 'custom',
      startDate: _fmt(start),
      endDate: _fmt(end),
      page: page,
      limit: limit,
    );
  }

  (DateTime, DateTime) get bounds {
    final a = DateTime(anchor.year, anchor.month, anchor.day);
    switch (unit) {
      case RangeUnit.day:
        return (a, a);
      case RangeUnit.week:
        final start = a.subtract(Duration(days: a.weekday - 1));
        return (start, start.add(const Duration(days: 6)));
      case RangeUnit.month:
        return (DateTime(a.year, a.month, 1), DateTime(a.year, a.month + 1, 0));
      case RangeUnit.year:
        return (DateTime(a.year, 1, 1), DateTime(a.year, 12, 31));
      case RangeUnit.all:
        return (a, a);
    }
  }

  RangeFilter shifted(int delta) {
    switch (unit) {
      case RangeUnit.day:
        return RangeFilter(
          unit: unit,
          anchor: DateTime(anchor.year, anchor.month, anchor.day + delta),
        );
      case RangeUnit.week:
        return RangeFilter(
          unit: unit,
          anchor: DateTime(anchor.year, anchor.month, anchor.day + 7 * delta),
        );
      case RangeUnit.month:
        return RangeFilter(
          unit: unit,
          anchor: DateTime(anchor.year, anchor.month + delta, 1),
        );
      case RangeUnit.year:
        return RangeFilter(
          unit: unit,
          anchor: DateTime(anchor.year + delta, 1, 1),
        );
      case RangeUnit.all:
        return this;
    }
  }

  static final DateTime entryDateMin = DateTime(2020);
  static final DateTime entryDateMax = DateTime(2100);

  DateTime get defaultEntryDate => entryDateFor(_todayFloor());

  DateTime entryDateFor(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    final range = _entryBounds;
    if (range == null) return _clampToWindow(day);

    final (start, end) = range;
    if (day.isBefore(start)) return _clampToWindow(start);
    if (day.isAfter(end)) return _clampToWindow(end);
    return _clampToWindow(day);
  }

  (DateTime, DateTime)? get _entryBounds {
    final period = salaryPeriod;
    if (period != null) {
      final start = DateTime.tryParse(period.startDate);
      final end = DateTime.tryParse(period.endDate);
      if (start == null || end == null) return null;
      return (
        DateTime(start.year, start.month, start.day),
        DateTime(end.year, end.month, end.day),
      );
    }
    if (unit == RangeUnit.all) return null;
    return bounds;
  }

  static DateTime _clampToWindow(DateTime date) {
    if (date.isBefore(entryDateMin)) return entryDateMin;
    if (date.isAfter(entryDateMax)) return entryDateMax;
    return date;
  }

  static DateTime _todayFloor() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String get label {
    if (salaryPeriod != null) return salaryPeriod!.name;
    final (start, end) = bounds;
    switch (unit) {
      case RangeUnit.day:
        return DateFormat('d MMM yyyy').format(start);
      case RangeUnit.week:
        return '${DateFormat('d MMM').format(start)} – '
            '${DateFormat('d MMM').format(end)}';
      case RangeUnit.month:
        return DateFormat('MMM yyyy').format(start);
      case RangeUnit.year:
        return DateFormat('yyyy').format(start);
      case RangeUnit.all:
        return 'All time';
    }
  }

  static String _fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  @override
  bool operator ==(Object other) =>
      other is RangeFilter &&
      other.unit == unit &&
      other.anchor == anchor &&
      other.salaryPeriod?.id == salaryPeriod?.id;

  @override
  int get hashCode => Object.hash(unit, anchor, salaryPeriod?.id);
}

final rangeFilterProvider = StateProvider<RangeFilter>(
  (ref) => RangeFilter.now(RangeUnit.day),
);

/// Free-text search query. Empty string means "no search" (normal pagination).
/// When non-empty, the controller loads every transaction in the active range
/// and filters locally by description / category name.
final transactionSearchProvider = StateProvider<String>((ref) => '');

/// Bumped after every successful create / edit / delete. Read models shown
/// outside the Transactions tab (dashboard, chart) watch it so a save made
/// from the navbar's + button on any tab shows up there right away.
final transactionsRevisionProvider = StateProvider<int>((ref) => 0);

final frequentAmountsProvider = FutureProvider.family<List<double>, String>((
  ref,
  type,
) {
  ref.watch(transactionsRevisionProvider);
  return ref.watch(transactionServiceProvider).frequentAmounts(type);
});
