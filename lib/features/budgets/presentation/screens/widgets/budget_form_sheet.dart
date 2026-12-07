import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/core/error/failure.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/core/theme/app_spacing.dart';
import 'package:pixel_pocket/core/theme/app_text_style.dart';
import 'package:pixel_pocket/core/utils/amount_editing_controller.dart';
import 'package:pixel_pocket/core/utils/currency_formatter.dart';
import 'package:pixel_pocket/core/widgets/pixel_amount_field.dart';
import 'package:pixel_pocket/core/widgets/pixel_bottom_sheet.dart';
import 'package:pixel_pocket/core/widgets/pixel_button.dart';
import 'package:pixel_pocket/core/widgets/pixel_confirm_dialog.dart';
import 'package:pixel_pocket/core/widgets/pixel_error_view.dart';
import 'package:pixel_pocket/core/widgets/pixel_select_chip.dart';
import 'package:pixel_pocket/core/widgets/pixel_snack_bar.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';
import 'package:pixel_pocket/features/budgets/presentation/controllers/budget_controller.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';
import 'package:pixel_pocket/features/categories/domain/models/category_model.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';

class BudgetFormSheet extends ConsumerWidget {
  const BudgetFormSheet({super.key, required this.period});

  final SalaryPeriodModel period;

  static Future<void> show(
    BuildContext context, {
    required SalaryPeriodModel period,
  }) {
    return showPixelBottomSheet<void>(
      context: context,
      enableDrag: false,
      builder: (_) => BudgetFormSheet(period: period),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(expenseCategoriesProvider);
    final budgets = ref.watch(budgetsForPeriodProvider(period.id));
    final target = ref.watch(savingsTargetProvider(period.id));
    final error = categories.error ?? budgets.error ?? target.error;

    return PixelBottomSheetFrame(
      title: 'BUDGET · ${period.name.toUpperCase()}',
      child: switch ((
        categories.valueOrNull,
        budgets.valueOrNull,
        target.valueOrNull,
      )) {
        (final expense?, final current?, final savings?) => _BudgetForm(
          periodId: period.id,
          categories: expense,
          budgets: current,
          savingsTarget: savings,
        ),
        _ when error != null => PixelErrorView(
          failure: asFailure(error),
          onRetry: () {
            ref.invalidate(categoriesProvider);
            ref.invalidate(budgetsForPeriodProvider(period.id));
            ref.invalidate(savingsTargetProvider(period.id));
          },
          compact: true,
        ),
        _ => const Padding(
          padding: AppSpacing.form,
          child: LinearProgressIndicator(),
        ),
      },
    );
  }
}

class _BudgetForm extends ConsumerStatefulWidget {
  const _BudgetForm({
    required this.periodId,
    required this.categories,
    required this.budgets,
    required this.savingsTarget,
  });

  final int periodId;
  final List<CategoryModel> categories;
  final List<BudgetModel> budgets;
  final double savingsTarget;

  @override
  ConsumerState<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<_BudgetForm> {
  late final List<CategoryModel> _budgeted;
  late final List<CategoryModel> _unbudgeted;
  late final Map<int, AmountEditingController> _controllers;
  late final Map<int, BudgetPace> _paces;
  late final Map<int, (double, BudgetPace)> _initialEntries;
  late final AmountEditingController _savings;
  late final double _initialSavings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final amounts = {for (final b in widget.budgets) b.categoryId: b.amount};
    _budgeted = widget.categories
        .where((c) => amounts.containsKey(c.id))
        .toList();
    _unbudgeted = widget.categories
        .where((c) => !amounts.containsKey(c.id))
        .toList();
    _controllers = {
      for (final c in widget.categories)
        c.id: AmountEditingController(amount: amounts[c.id]),
    };
    _paces = {for (final b in widget.budgets) b.categoryId: b.pace};
    _initialEntries = _entries();
    _savings = AmountEditingController(
      amount: widget.savingsTarget > 0 ? widget.savingsTarget : null,
    );
    _initialSavings = _savingsTarget;
  }

  double get _savingsTarget => _savings.amount > 0 ? _savings.amount : 0;

  List<Listenable> get _listenables => [..._controllers.values, _savings];

  Map<int, (double, BudgetPace)> _entries() => {
    for (final entry in _controllers.entries)
      if (entry.value.amount > 0)
        entry.key: (entry.value.amount, _paces[entry.key] ?? BudgetPace.none),
  };

  bool get _hasChanges =>
      !mapEquals(_entries(), _initialEntries) ||
      _savingsTarget != _initialSavings;

  Future<void> _confirmDiscard() async {
    final discard = await showPixelConfirm(
      context,
      title: 'Discard changes?',
      message: 'Your budget changes have not been saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      confirmVariant: PixelButtonVariant.danger,
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _savings.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final entries = _entries();
    try {
      await ref
          .read(budgetControllerProvider)
          .saveForPeriod(
            widget.periodId,
            {for (final e in entries.entries) e.key: e.value.$1},
            paces: {for (final e in entries.entries) e.key: e.value.$2},
            savingsTarget: _savingsTarget,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = e is Failure ? e.message : 'Failed to save budget';
      messenger.showPixelSnackBar(message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: AppSpacing.form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _savingsField(),
                for (final c in _budgeted) _field(c),
                if (_budgeted.isNotEmpty && _unbudgeted.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                    child: Text('NO BUDGET', style: AppTextStyles.overlineLg),
                  ),
                for (final c in _unbudgeted) _field(c),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            0,
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge(_listenables),
            builder: (context, _) => _TotalSummary(
              total: _controllers.values.fold(
                0,
                (sum, c) => c.amount > 0 ? sum + c.amount : sum,
              ),
              savingsTarget: _savingsTarget,
            ),
          ),
        ),
        Padding(
          padding: AppSpacing.form,
          child: PixelButton(
            label: 'SAVE BUDGET',
            isFullWidth: true,
            isLoading: _saving,
            onPressed: _saving ? null : _submit,
          ),
        ),
      ],
    );

    return ListenableBuilder(
      listenable: Listenable.merge(_listenables),
      builder: (context, child) => PopScope(
        canPop: !_hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_saving) _confirmDiscard();
        },
        child: child!,
      ),
      child: form,
    );
  }

  Widget _savingsField() {
    return Padding(
      key: const ValueKey('savings-field'),
      padding: const EdgeInsets.only(bottom: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('SAVINGS', style: AppTextStyles.overlineLg),
          const SizedBox(height: AppSpacing.s6),
          PixelAmountField(controller: _savings, showClear: true),
        ],
      ),
    );
  }

  Widget _field(CategoryModel category) {
    return Padding(
      key: ValueKey('budget-field-${category.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                color: AppColors.fromHex(category.color),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(category.name, style: AppTextStyles.bodyNormal),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s6),
          PixelAmountField(
            controller: _controllers[category.id]!,
            showClear: true,
          ),
          ListenableBuilder(
            listenable: _controllers[category.id]!,
            builder: (context, _) => _controllers[category.id]!.amount > 0
                ? _PaceChoice(
                    selected: _paces[category.id] ?? BudgetPace.none,
                    onSelect: (pace) =>
                        setState(() => _paces[category.id] = pace),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _TotalSummary extends ConsumerWidget {
  const _TotalSummary({required this.total, required this.savingsTarget});

  final double total;
  final double savingsTarget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowance = ref.watch(dailyAllowanceProvider).valueOrNull;
    final money = allowance?.basis ?? 0;
    final saved = allowance?.savedNet ?? 0;
    final savings = [savingsTarget, saved, 0.0].reduce(max);
    final left = money - savings - total;
    final hidden = ref.watch(balanceHiddenProvider);
    final isOver = money > 0 && left < 0;

    String amount(double value) =>
        hidden ? 'Rp ******' : CurrencyFormatter.format(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('TOTAL BUDGET', style: AppTextStyles.bodyNormal),
            ),
            Text(
              CurrencyFormatter.format(total),
              style: AppTextStyles.headingSmall.copyWith(
                color: isOver ? AppColors.expense : AppColors.textPrimary,
              ),
            ),
          ],
        ),
        if (money > 0) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(
            isOver
                ? "Over this period's money by ${amount(-left)}"
                : [
                    'of ${amount(money)}',
                    if (savings > 0) '${amount(savings)} savings',
                    '${amount(left)} unbudgeted',
                  ].join(' · '),
            style: AppTextStyles.captionMd.copyWith(
              color: isOver ? AppColors.expense : AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _PaceChoice extends StatelessWidget {
  const _PaceChoice({required this.selected, required this.onSelect});

  final BudgetPace selected;
  final ValueChanged<BudgetPace> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('PACE', style: AppTextStyles.overlineSm),
          for (final pace in BudgetPace.values)
            PixelSelectChip(
              label: pace.name.toUpperCase(),
              selected: pace == selected,
              onTap: () => onSelect(pace),
            ),
        ],
      ),
    );
  }
}
