import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/core/error/failure.dart';
import 'package:pixel_pocket/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pixel_pocket/features/backup/data/backup_serialization.dart';
import 'package:pixel_pocket/features/backup/data/datasources/backup_metadata_store.dart';
import 'package:pixel_pocket/features/backup/data/datasources/google_auth_client.dart';
import 'package:pixel_pocket/features/backup/data/datasources/sheets_data_source.dart';
import 'package:pixel_pocket/features/backup/data/repositories/backup_repository.dart';

GoogleAuthClient _unusedAuth() => GoogleAuthClient(AuthRemoteDataSource());

class _FakeSheets extends SheetsDataSource {
  _FakeSheets() : super(_unusedAuth());

  @override
  Future<List<String>> tabTitles(String spreadsheetId) async =>
      const ['Transactions', 'Categories', 'SalaryPeriods', 'Metadata'];

  @override
  Future<List<List<Object?>>> readTab(String spreadsheetId, String tab) async {
    switch (tab) {
      case 'Categories':
        return [categoriesHeader, ['7', 'Food', '#111111', 'expense']];
      case 'SalaryPeriods':
        return [salaryPeriodsHeader, ['3', 'Jul', '2026-07-01', '2026-07-31', '']];
      case 'Transactions':
        return [transactionsHeader, ['99', '2026-07-05', 'expense', '12', '7', 'kopi', '', '']];
      default:
        return [];
    }
  }
}

class _EmptySheets extends SheetsDataSource {
  _EmptySheets() : super(_unusedAuth());

  @override
  Future<List<String>> tabTitles(String spreadsheetId) async =>
      const ['Transactions', 'Categories', 'SalaryPeriods', 'Metadata'];

  @override
  Future<List<List<Object?>>> readTab(String spreadsheetId, String tab) async {
    switch (tab) {
      case 'Categories':
        return [categoriesHeader];
      case 'SalaryPeriods':
        return [salaryPeriodsHeader];
      case 'Transactions':
        return [];
      default:
        return [];
    }
  }
}

class _AccountsSheets extends SheetsDataSource {
  _AccountsSheets() : super(_unusedAuth());

  @override
  Future<List<String>> tabTitles(String spreadsheetId) async => backupTabs;

  @override
  Future<List<List<Object?>>> readTab(String spreadsheetId, String tab) async {
    switch (tab) {
      case 'Categories':
        return [categoriesHeader, ['7', 'Food', '#111111', 'expense']];
      case 'Accounts':
        return [
          accountsHeader,
          ['1', 'BCA', '#111111', '100000', 'false'],
          ['2', 'Dana', '', '0', 'true'],
        ];
      case 'Transactions':
        return [
          transactionsHeader,
          ['99', '2026-07-05', 'transfer', '50000', '', '', '', '', '1', '2', ''],
        ];
      default:
        return [];
    }
  }
}

class _RoundTripSheets extends SheetsDataSource {
  _RoundTripSheets() : super(_unusedAuth());

  final tabs = <String, List<List<Object?>>>{};
  final ensured = <String>[];

  @override
  Future<List<String>> tabTitles(String spreadsheetId) async =>
      tabs.keys.toList();

  @override
  Future<void> ensureTab(String spreadsheetId, String tab) async {
    ensured.add(tab);
    tabs.putIfAbsent(tab, () => []);
  }

  @override
  Future<void> writeTab(
    String spreadsheetId,
    String tab,
    List<List<Object?>> valuesWithHeader,
  ) async {
    tabs[tab] = valuesWithHeader;
  }

  @override
  Future<List<List<Object?>>> readTab(String spreadsheetId, String tab) async =>
      tabs[tab] ?? (throw StateError('missing tab $tab'));
}

void main() {
  late AppDatabase db;
  setUp(() {
    SharedPreferences.setMockInitialValues({'backup_spreadsheet_id': 'sheet123'});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  test('restore writes sheet rows into drift preserving ids and FK', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = BackupRepository(
      auth: _unusedAuth(),
      sheets: _FakeSheets(),
      db: db,
      meta: BackupMetadataStore(prefs),
    );
    await repo.restore();

    expect((await db.select(db.categories).getSingle()).id, 7);
    final tx = await db.select(db.transactions).getSingle();
    expect(tx.id, 99);
    expect(tx.categoryId, 7);
    expect(tx.description, 'kopi');
    expect((await db.select(db.salaryPeriods).getSingle()).salaryAmount, isNull);
    expect(tx.accountId, isNull);
    expect(await db.select(db.accounts).get(), isEmpty);
  });

  test('restore from an empty spreadsheet throws and keeps local data intact', () async {
    final prefs = await SharedPreferences.getInstance();
    await db.into(db.categories).insert(
        CategoriesCompanion.insert(id: const Value(1), name: 'Old', color: const Value('#000000'), type: 'expense'));
    final repo = BackupRepository(
      auth: _unusedAuth(),
      sheets: _EmptySheets(),
      db: db,
      meta: BackupMetadataStore(prefs),
    );

    await expectLater(repo.restore(), throwsA(isA<Failure>()));

    final cats = await db.select(db.categories).get();
    expect(cats.map((c) => c.id), [1]);
  });

  test('restore brings back accounts and the transaction account columns', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = BackupRepository(
      auth: _unusedAuth(),
      sheets: _AccountsSheets(),
      db: db,
      meta: BackupMetadataStore(prefs),
    );
    await repo.restore();

    final accounts = await db.select(db.accounts).get();
    expect(accounts.map((a) => a.name), ['BCA', 'Dana']);
    expect(accounts.first.openingBalance, 100000);
    expect(accounts.last.isArchived, isTrue);
    expect(accounts.last.color, isNull);
    final tx = await db.select(db.transactions).getSingle();
    expect(tx.accountId, 1);
    expect(tx.toAccountId, 2);
  });

  test('a backup carries budgets and restore brings them back', () async {
    final prefs = await SharedPreferences.getInstance();
    final sheets = _RoundTripSheets();
    BackupRepository repo(AppDatabase target) => BackupRepository(
          auth: _unusedAuth(),
          sheets: sheets,
          db: target,
          meta: BackupMetadataStore(prefs),
        );
    await db.into(db.categories).insert(CategoriesCompanion.insert(
        id: const Value(7), name: 'Meal', type: 'expense'));
    await db.into(db.salaryPeriods).insert(SalaryPeriodsCompanion.insert(
        id: const Value(3),
        name: 'Nov',
        startDate: '2026-11-25',
        endDate: '2026-12-24'));
    await db.into(db.budgets).insert(BudgetsCompanion.insert(
        periodId: 3,
        categoryId: 7,
        amount: 900000,
        pace: const Value('daily')));

    await repo(db).backup();

    expect(sheets.ensured, contains('Budgets'));
    expect(backupTabs, contains('Budgets'));
    expect(
      sheets.tabs['Metadata']!.any((r) => r[0] == 'budgets' && r[1] == '1'),
      isTrue,
    );

    final other = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(other.close);
    await repo(other).restore();

    final budget = await other.select(other.budgets).getSingle();
    expect(budget.periodId, 3);
    expect(budget.categoryId, 7);
    expect(budget.amount, 900000);
    expect(budget.pace, 'daily');
  });

  test('restoring a backup without a Budgets tab leaves no budgets', () async {
    final prefs = await SharedPreferences.getInstance();
    await db.into(db.budgets).insert(
        BudgetsCompanion.insert(periodId: 1, categoryId: 1, amount: 100));
    final repo = BackupRepository(
      auth: _unusedAuth(),
      sheets: _FakeSheets(),
      db: db,
      meta: BackupMetadataStore(prefs),
    );

    await repo.restore();

    expect(await db.select(db.budgets).get(), isEmpty);
    expect((await db.select(db.transactions).getSingle()).id, 99);
  });

  test('a Budgets tab without pace data restores budgets with no pace',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final sheets = _RoundTripSheets()
      ..tabs.addAll({
        'Categories': [categoriesHeader, ['7', 'Meal', '', 'expense']],
        'SalaryPeriods': [salaryPeriodsHeader],
        'Transactions': [transactionsHeader],
        'Budgets': [
          ['id', 'period_id', 'category_id', 'amount'],
          ['1', '3', '7', '900000'],
        ],
      });

    await BackupRepository(
      auth: _unusedAuth(),
      sheets: sheets,
      db: db,
      meta: BackupMetadataStore(prefs),
    ).restore();

    final budget = await db.select(db.budgets).getSingle();
    expect(budget.amount, 900000);
    expect(budget.pace, 'none');
  });

  test('a backup carries savings accounts and targets', () async {
    final prefs = await SharedPreferences.getInstance();
    final sheets = _RoundTripSheets();
    BackupRepository repo(AppDatabase target) => BackupRepository(
          auth: _unusedAuth(),
          sheets: sheets,
          db: target,
          meta: BackupMetadataStore(prefs),
        );
    await db.into(db.salaryPeriods).insert(SalaryPeriodsCompanion.insert(
        id: const Value(3),
        name: 'Dec',
        startDate: '2026-11-25',
        endDate: '2026-12-24'));
    await db.into(db.accounts).insert(AccountsCompanion.insert(
        name: 'Jago', isSavings: const Value(true)));
    await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'BCA'));
    await db.into(db.savingsTargets).insert(SavingsTargetsCompanion.insert(
        periodId: const Value(3), amount: 1000000));

    await repo(db).backup();

    expect(sheets.ensured, contains('Savings'));
    expect(backupTabs, contains('Savings'));
    expect(
      sheets.tabs['Metadata']!
          .any((r) => r[0] == 'savings_targets' && r[1] == '1'),
      isTrue,
    );

    final other = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(other.close);
    await repo(other).restore();

    final accounts = await other.select(other.accounts).get();
    expect(
      {for (final a in accounts) a.name: a.isSavings},
      {'Jago': true, 'BCA': false},
    );
    final target = await other.select(other.savingsTargets).getSingle();
    expect(target.periodId, 3);
    expect(target.amount, 1000000);
  });

  test('restoring a backup without a Savings tab leaves no targets', () async {
    final prefs = await SharedPreferences.getInstance();
    await db.into(db.savingsTargets).insert(SavingsTargetsCompanion.insert(
        periodId: const Value(1), amount: 100));
    final repo = BackupRepository(
      auth: _unusedAuth(),
      sheets: _AccountsSheets(),
      db: db,
      meta: BackupMetadataStore(prefs),
    );

    await repo.restore();

    expect(await db.select(db.savingsTargets).get(), isEmpty);
    final accounts = await db.select(db.accounts).get();
    expect(accounts, isNotEmpty);
    expect(accounts.every((a) => !a.isSavings), isTrue);
  });
}
