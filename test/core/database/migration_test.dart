import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/core/database/default_categories.dart';

const _v1Schema = [
  'CREATE TABLE "categories" ("id" INTEGER NOT NULL, "name" TEXT NOT NULL, '
      '"color" TEXT NULL, "type" TEXT NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "salary_periods" ("id" INTEGER NOT NULL, "name" TEXT NOT NULL, '
      '"start_date" TEXT NOT NULL, "end_date" TEXT NOT NULL, '
      '"salary_amount" REAL NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "transactions" ("id" INTEGER NOT NULL, '
      '"transaction_date" TEXT NOT NULL, "transaction_type" TEXT NOT NULL, '
      '"amount" REAL NOT NULL, "category_id" INTEGER NULL, '
      '"description" TEXT NULL, "created_at" TEXT NULL, '
      '"updated_at" TEXT NULL, PRIMARY KEY ("id"))',
];

const _v2Schema = [
  'CREATE TABLE "categories" ("id" INTEGER NOT NULL, "name" TEXT NOT NULL, '
      '"color" TEXT NULL, "type" TEXT NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "salary_periods" ("id" INTEGER NOT NULL, "name" TEXT NOT NULL, '
      '"start_date" TEXT NOT NULL, "end_date" TEXT NOT NULL, '
      '"salary_amount" REAL NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "transactions" ("id" INTEGER NOT NULL, '
      '"transaction_date" TEXT NOT NULL, "transaction_type" TEXT NOT NULL, '
      '"amount" REAL NOT NULL, "category_id" INTEGER NULL, '
      '"description" TEXT NULL, "created_at" TEXT NULL, '
      '"updated_at" TEXT NULL, "account_id" INTEGER NULL, '
      '"to_account_id" INTEGER NULL, "linked_transaction_id" INTEGER NULL, '
      'PRIMARY KEY ("id"))',
  'CREATE TABLE "accounts" ("id" INTEGER NOT NULL, "name" TEXT NOT NULL, '
      '"color" TEXT NULL, "opening_balance" REAL NOT NULL DEFAULT 0.0, '
      '"is_archived" INTEGER NOT NULL DEFAULT 0 '
      'CHECK ("is_archived" IN (0, 1)), PRIMARY KEY ("id"))',
];

const _v4BudgetsTable =
    'CREATE TABLE "budgets" ("id" INTEGER NOT NULL, '
    '"period_id" INTEGER NOT NULL, "category_id" INTEGER NOT NULL, '
    '"amount" REAL NOT NULL, PRIMARY KEY ("id"), '
    'UNIQUE ("period_id", "category_id"))';

const _v5BudgetsTable =
    'CREATE TABLE "budgets" ("id" INTEGER NOT NULL, '
    '"period_id" INTEGER NOT NULL, "category_id" INTEGER NOT NULL, '
    '"amount" REAL NOT NULL, "pace" TEXT NOT NULL DEFAULT \'none\', '
    'PRIMARY KEY ("id"), UNIQUE ("period_id", "category_id"))';

AppDatabase _openV5() {
  return AppDatabase.forTesting(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in _v2Schema) {
          raw.execute(sql);
        }
        raw.execute(
          'ALTER TABLE "accounts" '
          'ADD COLUMN "sort_order" INTEGER NOT NULL DEFAULT 0',
        );
        raw.execute(_v5BudgetsTable);
        raw.execute(
          "INSERT INTO salary_periods "
          "(id, name, start_date, end_date, salary_amount) "
          "VALUES (4, 'Nov', '2026-11-25', '2026-12-24', 6000000)",
        );
        raw.execute(
          "INSERT INTO accounts "
          "(id, name, color, opening_balance, is_archived, sort_order) "
          "VALUES (1, 'BCA', '#386694', 100000, 0, 2), "
          "(2, 'Jago', NULL, 0, 0, 1)",
        );
        raw.execute(
          "INSERT INTO budgets (id, period_id, category_id, amount, pace) "
          "VALUES (1, 4, 9, 900000, 'daily')",
        );
        raw.execute(
          "INSERT INTO transactions (id, transaction_date, transaction_type, "
          "amount, account_id, to_account_id) "
          "VALUES (7, '2026-11-26', 'transfer', 500000, 1, 2)",
        );
        raw.execute('PRAGMA user_version = 5');
      },
    ),
  );
}

AppDatabase _openV4() {
  return AppDatabase.forTesting(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in _v2Schema) {
          raw.execute(sql);
        }
        raw.execute(
          'ALTER TABLE "accounts" '
          'ADD COLUMN "sort_order" INTEGER NOT NULL DEFAULT 0',
        );
        raw.execute(_v4BudgetsTable);
        raw.execute(
          "INSERT INTO salary_periods "
          "(id, name, start_date, end_date, salary_amount) "
          "VALUES (4, 'Nov', '2026-11-25', '2026-12-24', 6000000)",
        );
        raw.execute(
          "INSERT INTO budgets (id, period_id, category_id, amount) "
          "VALUES (1, 4, 9, 900000), (2, 4, 3, 300000)",
        );
        raw.execute('PRAGMA user_version = 4');
      },
    ),
  );
}

AppDatabase _openV3() {
  return AppDatabase.forTesting(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in _v2Schema) {
          raw.execute(sql);
        }
        raw.execute(
          'ALTER TABLE "accounts" '
          'ADD COLUMN "sort_order" INTEGER NOT NULL DEFAULT 0',
        );
        raw.execute(
          "INSERT INTO categories (id, name, color, type) "
          "VALUES (1, 'Food', '#111111', 'expense')",
        );
        raw.execute(
          "INSERT INTO salary_periods "
          "(id, name, start_date, end_date, salary_amount) "
          "VALUES (4, 'Nov', '2026-11-25', '2026-12-24', 6000000)",
        );
        raw.execute(
          "INSERT INTO accounts "
          "(id, name, color, opening_balance, is_archived, sort_order) "
          "VALUES (1, 'BCA', '#386694', 100000, 0, 3)",
        );
        raw.execute(
          "INSERT INTO transactions (id, transaction_date, transaction_type, "
          "amount, category_id, account_id) "
          "VALUES (7, '2026-11-26', 'expense', 30000, 1, 1)",
        );
        raw.execute('PRAGMA user_version = 3');
      },
    ),
  );
}

AppDatabase _openV2() {
  return AppDatabase.forTesting(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in _v2Schema) {
          raw.execute(sql);
        }
        raw.execute(
          "INSERT INTO categories (id, name, color, type) VALUES "
          "(1, 'Food', '#111111', 'expense'), "
          "(19, 'Admin Fee', '#8C6B6B', 'expense')",
        );
        raw.execute(
          "INSERT INTO accounts (id, name, color, opening_balance, is_archived) "
          "VALUES (1, 'BCA', '#386694', 100000, 0), (2, 'Dana', NULL, 0, 0)",
        );
        raw.execute(
          "INSERT INTO transactions (id, transaction_date, transaction_type, "
          "amount, account_id, to_account_id) "
          "VALUES (7, '2026-10-01', 'transfer', 30000, 1, 2)",
        );
        raw.execute('PRAGMA user_version = 2');
      },
    ),
  );
}

AppDatabase _openV1({required bool withCategories}) {
  return AppDatabase.forTesting(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in _v1Schema) {
          raw.execute(sql);
        }
        if (withCategories) {
          raw.execute(
            "INSERT INTO categories (id, name, color, type) "
            "VALUES (1, 'Food', '#111111', 'expense')",
          );
        }
        raw.execute(
          "INSERT INTO transactions "
          "(id, transaction_date, transaction_type, amount, category_id) "
          "VALUES (5, '2026-07-01', 'expense', 12000, 1)",
        );
        raw.execute('PRAGMA user_version = 1');
      },
    ),
  );
}

void main() {
  test('upgrading from v1 keeps old rows and adds the account columns as null',
      () async {
    final db = _openV1(withCategories: true);
    addTearDown(db.close);

    final tx = await db.select(db.transactions).getSingle();
    expect(tx.id, 5);
    expect(tx.amount, 12000);
    expect(tx.categoryId, 1);
    expect(tx.accountId, isNull);
    expect(tx.toAccountId, isNull);
    expect(tx.linkedTransactionId, isNull);
    expect(await db.select(db.accounts).get(), isEmpty);
  });

  test('upgrading from v1 adds the Admin Fee category exactly once', () async {
    final db = _openV1(withCategories: true);
    addTearDown(db.close);

    final cats = await db.select(db.categories).get();
    expect(cats.map((c) => c.name), containsAll(['Food', adminFeeCategoryName]));
    expect(cats.where((c) => c.name == adminFeeCategoryName).length, 1);
    final feeId = cats.firstWhere((c) => c.name == adminFeeCategoryName).id;
    expect(await db.adminFeeCategoryId(), feeId);
  });

  test('upgrading a v1 database without categories still lets the seed run',
      () async {
    final db = _openV1(withCategories: false);
    addTearDown(db.close);

    expect(await db.select(db.categories).get(), isEmpty);
    await db.seedDefaultCategoriesIfEmpty();
    expect((await db.select(db.categories).get()).length, 19);
  });

  test('accounts can be written after the upgrade', () async {
    final db = _openV1(withCategories: true);
    addTearDown(db.close);

    final id = await db
        .into(db.accounts)
        .insert(AccountsCompanion.insert(name: 'BCA'));
    final row = await (db.select(db.accounts)..where((a) => a.id.equals(id)))
        .getSingle();
    expect(row.openingBalance, 0);
    expect(row.isArchived, isFalse);
    expect(row.sortOrder, 0);
  });

  test('upgrading from v2 adds the account order and keeps every row', () async {
    final db = _openV2();
    addTearDown(db.close);

    final accounts = await (db.select(db.accounts)
          ..orderBy([(a) => OrderingTerm.asc(a.sortOrder), (a) => OrderingTerm.asc(a.id)]))
        .get();
    expect(accounts.map((a) => a.name), ['BCA', 'Dana']);
    expect(accounts.map((a) => a.sortOrder), [0, 0]);
    expect(accounts.first.openingBalance, 100000);
    expect(accounts.first.color, '#386694');

    final tx = await db.select(db.transactions).getSingle();
    expect(tx.transactionType, 'transfer');
    expect(tx.accountId, 1);
    expect(tx.toAccountId, 2);

    final fees = await (db.select(db.categories)
          ..where((c) => c.name.equals(adminFeeCategoryName)))
        .get();
    expect(fees.length, 1);
  });

  test('upgrading from v3 adds an empty budgets table and keeps every row',
      () async {
    final db = _openV3();
    addTearDown(db.close);

    expect(await db.select(db.budgets).get(), isEmpty);
    expect((await db.select(db.categories).getSingle()).name, 'Food');
    expect((await db.select(db.salaryPeriods).getSingle()).salaryAmount,
        6000000);
    expect((await db.select(db.accounts).getSingle()).sortOrder, 3);
    final tx = await db.select(db.transactions).getSingle();
    expect(tx.id, 7);
    expect(tx.amount, 30000);
    expect(tx.accountId, 1);
  });

  test('budgets can be written after upgrading from v1 and v2', () async {
    for (final db in [_openV1(withCategories: true), _openV2()]) {
      addTearDown(db.close);
      await db.into(db.budgets).insert(
            BudgetsCompanion.insert(periodId: 1, categoryId: 1, amount: 1000),
          );
      expect((await db.select(db.budgets).getSingle()).amount, 1000);
    }
  });

  test('upgrading from v4 keeps the budgets and gives them no pace', () async {
    final db = _openV4();
    addTearDown(db.close);

    final budgets = await (db.select(db.budgets)
          ..orderBy([(b) => OrderingTerm.asc(b.id)]))
        .get();
    expect(budgets.map((b) => (b.periodId, b.categoryId, b.amount)),
        [(4, 9, 900000.0), (4, 3, 300000.0)]);
    expect(budgets.map((b) => b.pace), ['none', 'none']);
    expect((await db.select(db.salaryPeriods).getSingle()).salaryAmount,
        6000000);
  });

  test('every older version ends up with a pace column on budgets', () async {
    final databases = [
      _openV1(withCategories: true),
      _openV2(),
      _openV3(),
      _openV4(),
    ];
    for (final db in databases) {
      addTearDown(db.close);
      await db.into(db.budgets).insert(
            BudgetsCompanion.insert(periodId: 8, categoryId: 1, amount: 1000),
          );
      final row = await (db.select(db.budgets)
            ..where((b) => b.periodId.equals(8)))
          .getSingle();
      expect(row.pace, 'none');
    }
  });

  test('upgrading from v5 keeps every row and marks no account as savings',
      () async {
    final db = _openV5();
    addTearDown(db.close);

    final accounts = await (db.select(db.accounts)
          ..orderBy([(a) => OrderingTerm.asc(a.id)]))
        .get();
    expect(accounts.map((a) => (a.name, a.sortOrder, a.isSavings)),
        [('BCA', 2, false), ('Jago', 1, false)]);
    final budget = await db.select(db.budgets).getSingle();
    expect((budget.amount, budget.pace), (900000.0, 'daily'));
    final tx = await db.select(db.transactions).getSingle();
    expect((tx.amount, tx.accountId, tx.toAccountId), (500000.0, 1, 2));
    expect(await db.select(db.savingsTargets).get(), isEmpty);
  });

  test('every older version ends up with savings accounts and targets',
      () async {
    final databases = [
      _openV1(withCategories: true),
      _openV2(),
      _openV3(),
      _openV4(),
      _openV5(),
    ];
    for (final db in databases) {
      addTearDown(db.close);
      expect(
        (await db.select(db.accounts).get()).every((a) => !a.isSavings),
        isTrue,
      );
      final id = await db.into(db.accounts).insert(
            AccountsCompanion.insert(
              name: 'Tabungan',
              isSavings: const Value(true),
            ),
          );
      final row = await (db.select(db.accounts)..where((a) => a.id.equals(id)))
          .getSingle();
      expect(row.isSavings, isTrue);
      expect(await db.select(db.savingsTargets).get(), isEmpty);
      await db.into(db.savingsTargets).insert(
            SavingsTargetsCompanion.insert(
              periodId: const Value(4),
              amount: 1000000,
            ),
          );
      expect((await db.select(db.savingsTargets).getSingle()).amount, 1000000);
    }
  });
}
