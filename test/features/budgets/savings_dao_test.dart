import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/budgets/data/datasources/savings_dao.dart';

void main() {
  late AppDatabase db;
  late SavingsDao dao;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = SavingsDao(db);
  });
  tearDown(() => db.close());

  Future<int> account(String name, {bool savings = false}) => db
      .into(db.accounts)
      .insert(AccountsCompanion.insert(name: name, isSavings: Value(savings)));

  Future<int> transfer(String date, int from, int to, double amount) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          transactionDate: date,
          transactionType: 'transfer',
          amount: amount,
          accountId: Value(from),
          toAccountId: Value(to),
        ),
      );

  Future<double> december() =>
      dao.netTransferToSavings('2026-11-25', '2026-12-24');

  test('saving then taking some back leaves the difference', () async {
    final gopay = await account('GoPay');
    final jago = await account('Jago', savings: true);
    await transfer('2026-11-26', gopay, jago, 1500000);
    await transfer('2026-12-05', jago, gopay, 300000);

    expect(await december(), 1200000);
  });

  test('moving money between two savings accounts does not count', () async {
    final jago = await account('Jago', savings: true);
    final bcaSaving = await account('BCA Tabungan', savings: true);
    await transfer('2026-12-01', jago, bcaSaving, 500000);

    expect(await december(), 0);
  });

  test('moving money between two spending accounts does not count', () async {
    final bca = await account('BCA');
    final gopay = await account('GoPay');
    await transfer('2026-12-01', bca, gopay, 500000);

    expect(await december(), 0);
  });

  test('transfers outside the period do not count', () async {
    final bca = await account('BCA');
    final jago = await account('Jago', savings: true);
    await transfer('2026-11-24', bca, jago, 1000000);
    await transfer('2026-12-25', bca, jago, 1000000);
    await transfer('2026-12-24', bca, jago, 200000);

    expect(await december(), 200000);
  });

  test('marking an account later counts its earlier transfers', () async {
    final bca = await account('BCA');
    final jago = await account('Jago');
    await transfer('2026-12-01', bca, jago, 1000000);
    expect(await december(), 0);

    await (db.update(db.accounts)..where((a) => a.id.equals(jago))).write(
      const AccountsCompanion(isSavings: Value(true)),
    );

    expect(await december(), 1000000);
  });

  test('the admin fee of a transfer to savings is not counted', () async {
    final bca = await account('BCA');
    final jago = await account('Jago', savings: true);
    final id = await transfer('2026-12-01', bca, jago, 1000000);
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            transactionDate: '2026-12-01',
            transactionType: 'expense',
            amount: 2500,
            accountId: Value(bca),
            linkedTransactionId: Value(id),
          ),
        );

    expect(await december(), 1000000);
  });
}
