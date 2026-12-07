import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/features/backup/application/auto_backup_coordinator.dart';
import 'package:pixel_pocket/features/budgets/application/services/budget_service.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';

class BudgetController {
  BudgetController(this._ref);

  final Ref _ref;

  Future<void> saveForPeriod(
    int periodId,
    Map<int, double> amountsByCategory, {
    Map<int, BudgetPace> paces = const {},
    double? savingsTarget,
  }) async {
    await _ref
        .read(budgetServiceProvider)
        .save(
          periodId,
          amountsByCategory,
          paces: paces,
          savingsTarget: savingsTarget,
        );
    _ref.read(budgetsRevisionProvider.notifier).state++;
    unawaited(_ref.read(autoBackupCoordinatorProvider).markDirty());
  }
}

final budgetControllerProvider = Provider<BudgetController>(
  (ref) => BudgetController(ref),
);
