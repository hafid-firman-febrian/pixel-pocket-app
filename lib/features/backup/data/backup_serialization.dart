import 'package:drift/drift.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';

const categoriesHeader = ['id', 'name', 'color', 'type'];
const salaryPeriodsHeader = ['id', 'name', 'start_date', 'end_date', 'salary_amount'];
const transactionsHeader = [
  'id', 'transaction_date', 'transaction_type', 'amount',
  'category_id', 'description', 'created_at', 'updated_at',
  'account_id', 'to_account_id', 'linked_transaction_id',
];
const accountsHeader = [
  'id', 'name', 'color', 'opening_balance', 'is_archived', 'sort_order',
  'is_savings',
];
const budgetsHeader = ['id', 'period_id', 'category_id', 'amount', 'pace'];
const savingsHeader = ['period_id', 'amount'];

String _s(Object? v) => v == null ? '' : v.toString();
String? _nullable(Object? v) {
  final s = v?.toString() ?? '';
  return s.isEmpty ? null : s;
}
int _int(Object? v) => int.parse(v.toString());
int? _intN(Object? v) {
  final s = v?.toString() ?? '';
  return s.isEmpty ? null : int.parse(s);
}
double _double(Object? v) => double.parse(v.toString());
double? _doubleN(Object? v) {
  final s = v?.toString() ?? '';
  return s.isEmpty ? null : double.parse(s);
}

List<Object?> padRow(List<Object?> row, int width) => row.length >= width
    ? row
    : [...row, ...List.filled(width - row.length, '')];

List<Object?> categoryToRow(Category c) => [_s(c.id), _s(c.name), _s(c.color), _s(c.type)];

CategoriesCompanion categoryFromRow(List<Object?> r) => CategoriesCompanion(
  id: Value(_int(r[0])),
  name: Value(r[1].toString()),
  color: Value(_nullable(r[2])),
  type: Value(r[3].toString()),
);

List<Object?> salaryPeriodToRow(SalaryPeriod p) =>
  [_s(p.id), _s(p.name), _s(p.startDate), _s(p.endDate), _s(p.salaryAmount)];

SalaryPeriodsCompanion salaryPeriodFromRow(List<Object?> r) => SalaryPeriodsCompanion(
  id: Value(_int(r[0])),
  name: Value(r[1].toString()),
  startDate: Value(r[2].toString()),
  endDate: Value(r[3].toString()),
  salaryAmount: Value(_doubleN(r[4])),
);

List<Object?> transactionToRow(Transaction t) => [
  _s(t.id), _s(t.transactionDate), _s(t.transactionType), _s(t.amount),
  _s(t.categoryId), _s(t.description), _s(t.createdAt), _s(t.updatedAt),
  _s(t.accountId), _s(t.toAccountId), _s(t.linkedTransactionId),
];

TransactionsCompanion transactionFromRow(List<Object?> r) => TransactionsCompanion(
  id: Value(_int(r[0])),
  transactionDate: Value(r[1].toString()),
  transactionType: Value(r[2].toString()),
  amount: Value(_double(r[3])),
  categoryId: Value(_intN(r[4])),
  description: Value(_nullable(r[5])),
  createdAt: Value(_nullable(r[6])),
  updatedAt: Value(_nullable(r[7])),
  accountId: Value(_intN(r[8])),
  toAccountId: Value(_intN(r[9])),
  linkedTransactionId: Value(_intN(r[10])),
);

List<Object?> accountToRow(Account a) => [
  _s(a.id), _s(a.name), _s(a.color), _s(a.openingBalance), _s(a.isArchived),
  _s(a.sortOrder), _s(a.isSavings),
];

AccountsCompanion accountFromRow(List<Object?> r) => AccountsCompanion(
  id: Value(_int(r[0])),
  name: Value(r[1].toString()),
  color: Value(_nullable(r[2])),
  openingBalance: Value(_doubleN(r[3]) ?? 0),
  isArchived: Value(r[4].toString().toLowerCase() == 'true'),
  sortOrder: Value(_intN(r[5]) ?? 0),
  isSavings: Value(r[6].toString().toLowerCase() == 'true'),
);

List<Object?> budgetToRow(Budget b) =>
    [_s(b.id), _s(b.periodId), _s(b.categoryId), _s(b.amount), _s(b.pace)];

BudgetsCompanion budgetFromRow(List<Object?> r) => BudgetsCompanion(
  id: Value(_int(r[0])),
  periodId: Value(_int(r[1])),
  categoryId: Value(_int(r[2])),
  amount: Value(_double(r[3])),
  pace: Value(BudgetPace.parse(_nullable(r[4])).name),
);

List<Object?> savingsTargetToRow(SavingsTarget t) =>
    [_s(t.periodId), _s(t.amount)];

SavingsTargetsCompanion savingsTargetFromRow(List<Object?> r) =>
    SavingsTargetsCompanion(
      periodId: Value(_int(r[0])),
      amount: Value(_double(r[1])),
    );

class RemoteBackupSummary {
  const RemoteBackupSummary({
    required this.transactions,
    required this.categories,
    required this.salaryPeriods,
    this.accounts = 0,
    this.lastBackupAt,
  });

  final int transactions;
  final int categories;
  final int salaryPeriods;
  final int accounts;
  final DateTime? lastBackupAt;

  bool get isEmpty =>
      transactions == 0 &&
      categories == 0 &&
      salaryPeriods == 0 &&
      accounts == 0;
}

RemoteBackupSummary? remoteSummaryFromMetadataRows(List<List<Object?>> rows) {
  final values = <String, String>{};
  for (final row in rows) {
    if (row.length < 2) continue;
    values[_s(row[0])] = _s(row[1]);
  }
  final transactions = int.tryParse(values['transactions'] ?? '');
  final categories = int.tryParse(values['categories'] ?? '');
  final salaryPeriods = int.tryParse(values['salary_periods'] ?? '');
  final accounts = int.tryParse(values['accounts'] ?? '');
  if (transactions == null &&
      categories == null &&
      salaryPeriods == null &&
      accounts == null) {
    return null;
  }
  return RemoteBackupSummary(
    transactions: transactions ?? 0,
    categories: categories ?? 0,
    salaryPeriods: salaryPeriods ?? 0,
    accounts: accounts ?? 0,
    lastBackupAt: DateTime.tryParse(values['last_backup_at'] ?? ''),
  );
}
