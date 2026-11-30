import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/features/accounts/presentation/states/account_state.dart';
import 'package:pixel_pocket/features/backup/application/auto_backup_coordinator.dart';
import 'package:pixel_pocket/features/backup/application/services/backup_service.dart';
import 'package:pixel_pocket/features/backup/presentation/states/backup_state.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/salary_period/presentation/states/salary_period_state.dart';
import 'package:pixel_pocket/features/transactions/presentation/controllers/transaction_controller.dart';
import 'package:pixel_pocket/features/transactions/presentation/states/transaction_state.dart';

class BackupController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  BackupService get _service => ref.read(backupServiceProvider);

  Future<bool> connect() =>
      _run(BackupAction.connect, () => _service.connect());
  Future<bool> backup() => _run(BackupAction.backup, () => _service.backup());
  Future<bool> disconnect() =>
      _run(BackupAction.disconnect, () => _service.disconnect());
  Future<bool> keepLocalData() =>
      _run(BackupAction.keepLocal, () => _service.keepLocalData());

  Future<bool> restore() => _run(BackupAction.restore, () async {
    await _service.restore();
    _invalidateData();
  });

  Future<bool> _run(
    BackupAction runningAction,
    Future<void> Function() action,
  ) async {
    ref.read(backupRunningActionProvider.notifier).state = runningAction;
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
    ref.read(backupRunningActionProvider.notifier).state = null;
    ref.invalidate(backupStatusProvider);
    ref.read(autoBackupStatusProvider.notifier).sync();
    return !state.hasError;
  }

  void _invalidateData() {
    ref.invalidate(categoriesProvider);
    ref.invalidate(transactionsControllerProvider);
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(expensesByCategoryProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(salaryPeriodProvider);
    ref.invalidate(accountsProvider);
    ref.invalidate(accountBalancesProvider);
    ref.invalidate(lastUsedAccountIdProvider);
    ref.read(transactionsRevisionProvider.notifier).state++;
    ref.read(budgetsRevisionProvider.notifier).state++;
  }
}

final backupControllerProvider =
    AutoDisposeAsyncNotifierProvider<BackupController, void>(
      BackupController.new,
    );
