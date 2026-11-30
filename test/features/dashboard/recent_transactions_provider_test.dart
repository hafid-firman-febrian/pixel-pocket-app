import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/database/app_database.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';

void main() {
  test(
    'recent shows only the three latest transactions of the period',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      for (var day = 1; day <= 6; day++) {
        await db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                transactionDate: '2026-11-0$day',
                transactionType: 'expense',
                amount: day * 1000,
              ),
            );
      }
      container.read(selectedPeriodProvider.notifier).state =
          const AllPeriods();

      final recent = await container.read(recentTransactionsProvider.future);

      expect(recent.map((t) => t.transactionDate), [
        '2026-11-06',
        '2026-11-05',
        '2026-11-04',
      ]);
    },
  );
}
