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
    final error = categories.error ?? budgets.error;

    return PixelBottomSheetFrame(
      title: 'BUDGET · ${period.name.toUpperCase()}',
      child: switch ((categories.valueOrNull, budgets.valueOrNull)) {
        (final expense?, final current?) => _BudgetForm(
          periodId: period.id,
          categories: expense,
          budgets: current,
        ),
        _ when error != null => PixelErrorView(
          failure: asFailure(error),
          onRetry: () {
            ref.invalidate(categoriesProvider);
            ref.invalidate(budgetsForPeriodProvider(period.id));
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
  });

  final int periodId;
  final List<CategoryModel> categories;
  final List<BudgetModel> budgets;

  @override
  ConsumerState<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<_BudgetForm> {
  late final List<CategoryModel> _budgeted;
  late final List<CategoryModel> _unbudgeted;
  late final Map<int, AmountEditingController> _controllers;
  late final Map<int, BudgetPace> _paces;
  late final Map<int, (double, BudgetPace)> _initialEntries;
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
  }

  Map<int, (double, BudgetPace)> _entries() => {
    for (final entry in _controllers.entries)
      if (entry.value.amount > 0)
        entry.key: (entry.value.amount, _paces[entry.key] ?? BudgetPace.none),
  };

  bool get _hasChanges => !mapEquals(_entries(), _initialEntries);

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
            listenable: Listenable.merge(_controllers.values.toList()),
            builder: (context, _) => _TotalSummary(
              total: _controllers.values.fold(
                0,
                (sum, c) => c.amount > 0 ? sum + c.amount : sum,
              ),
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
      listenable: Listenable.merge(_controllers.values.toList()),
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
  const _TotalSummary({required this.total});

  final double total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(dailyAllowanceProvider).valueOrNull?.basis ?? 0;
    final hidden = ref.watch(balanceHiddenProvider);
    final isOver = money > 0 && total > money;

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
                ? "Over this period's money by ${amount(total - money)}"
                : 'of ${amount(money)} · ${amount(money - total)} unbudgeted',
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
