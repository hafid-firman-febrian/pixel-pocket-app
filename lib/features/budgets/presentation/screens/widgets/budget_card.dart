import 'package:flutter/material.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/core/theme/app_sizing.dart';
import 'package:pixel_pocket/core/theme/app_spacing.dart';
import 'package:pixel_pocket/core/theme/app_text_style.dart';
import 'package:pixel_pocket/core/utils/currency_formatter.dart';
import 'package:pixel_pocket/core/widgets/pixel_button.dart';
import 'package:pixel_pocket/core/widgets/pixel_card.dart';
import 'package:pixel_pocket/core/widgets/pixel_expandable.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_progress.dart';
import 'package:pixel_pocket/features/budgets/presentation/screens/widgets/budget_form_sheet.dart';
import 'package:pixel_pocket/features/dashboard/presentation/screens/widgets/category_transactions_sheet.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';
import 'package:pixelarticons/pixel.dart';
import 'package:skeletonizer/skeletonizer.dart';

const _collapsedCount = 3;

class BudgetCard extends StatefulWidget {
  const BudgetCard({super.key, required this.items, required this.period});

  final List<BudgetProgress> items;
  final SalaryPeriodModel? period;

  @override
  State<BudgetCard> createState() => _BudgetCardState();
}

class _BudgetCardState extends State<BudgetCard> {
  bool _budgetedExpanded = false;
  bool _othersExpanded = false;

  @override
  Widget build(BuildContext context) {
    final period = widget.period;
    final budgeted = widget.items.where((i) => i.hasBudget).toList();
    final others = widget.items.where((i) => !i.hasBudget).toList();
    final canSet = period != null && budgeted.isEmpty;

    final sections = <Widget>[
      if (canSet)
        PixelButton(
          label: 'SET BUDGET',
          icon: Pixel.plus,
          isFullWidth: true,
          onPressed: () => BudgetFormSheet.show(context, period: period),
        ),
      if (budgeted.isNotEmpty)
        _rows(
          budgeted,
          expanded: _budgetedExpanded,
          onToggle: () =>
              setState(() => _budgetedExpanded = !_budgetedExpanded),
        ),
      if (budgeted.isNotEmpty && others.isNotEmpty) ...[
        const Divider(height: 1, color: AppColors.border),
        Text('OTHER SPENDING', style: AppTextStyles.overlineLg),
      ],
      if (others.isNotEmpty)
        _rows(
          others,
          expanded: _othersExpanded,
          onToggle: () => setState(() => _othersExpanded = !_othersExpanded),
        ),
      if (widget.items.isEmpty)
        Text(
          'No expenses for this period.',
          style: AppTextStyles.bodyNormal.copyWith(color: AppColors.textMuted),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              period == null ? 'EXPENSES BY CATEGORY' : 'BUDGET',
              style: AppTextStyles.bodyNormal,
            ),
            if (period != null && budgeted.isNotEmpty)
              _EditAction(
                onTap: () => BudgetFormSheet.show(context, period: period),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        SizedBox(
          width: double.infinity,
          child: PixelCard(
            padding: AppSpacing.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < sections.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.section),
                  sections[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _rows(
    List<BudgetProgress> items, {
    required bool expanded,
    required VoidCallback onToggle,
  }) {
    final hidden = items.length - _collapsedCount;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, item) in items.take(_collapsedCount).indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.section),
          _row(item),
        ],
        if (hidden > 0) ...[
          PixelExpandable(
            expanded: expanded,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items.skip(_collapsedCount)) ...[
                  const SizedBox(height: AppSpacing.section),
                  _row(item),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          _MoreButton(
            label: expanded ? 'Show less' : 'Show $hidden more',
            expanded: expanded,
            onTap: onToggle,
          ),
        ],
      ],
    );
  }

  Widget _row(BudgetProgress item) {
    return InkWell(
      onTap: () => CategoryTransactionsSheet.show(
        context,
        categoryId: item.categoryId,
        categoryName: item.name,
      ),
      child: item.hasBudget ? _BudgetRow(item: item) : _SpendingRow(item: item),
    );
  }
}

class BudgetCardSkeleton extends StatelessWidget {
  const BudgetCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Skeletonizer(
      child: BudgetCard(
        period: null,
        items: [
          BudgetProgress(
            categoryId: 0,
            name: 'Category',
            spent: 100000,
            share: 60,
          ),
          BudgetProgress(
            categoryId: 1,
            name: 'Category',
            spent: 50000,
            share: 30,
          ),
        ],
      ),
    );
  }
}

class _EditAction extends StatelessWidget {
  const _EditAction({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Row(
          children: [
            Text(
              'EDIT',
              style: AppTextStyles.overlineLg.copyWith(
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.s4),
            const Icon(
              Pixel.chevronright,
              size: AppSizing.iconSm,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _RowHeader extends StatelessWidget {
  const _RowHeader({required this.item, required this.amount});

  final BudgetProgress item;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          color: AppColors.fromHex(item.colorHex),
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: Text(
            item.name,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyNormal,
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        Text(
          amount,
          style: AppTextStyles.bodyNormal.copyWith(fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({required this.item});

  final BudgetProgress item;

  String get _percent {
    final rounded = (item.ratio! * 100).round();
    return '${item.ratio! < 1 && rounded > 99 ? 99 : rounded}%';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RowHeader(
          item: item,
          amount:
              '${CurrencyFormatter.format(item.spent)} / '
              '${CurrencyFormatter.format(item.budget!)}',
        ),
        const SizedBox(height: AppSpacing.s6),
        Row(
          children: [
            Expanded(
              child: _Bar(
                id: item.categoryId,
                fraction: item.ratio!,
                color: item.isOver
                    ? AppColors.expense
                    : AppColors.fromHex(item.colorHex),
                pace: item.pace,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              _percent,
              style: AppTextStyles.overlineSm.copyWith(
                color: item.isOver
                    ? AppColors.expense
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        if (item.isOver) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Over by ${CurrencyFormatter.format(item.overAmount)}',
            style: AppTextStyles.captionMd.copyWith(color: AppColors.expense),
          ),
        ],
      ],
    );
  }
}

class _SpendingRow extends StatelessWidget {
  const _SpendingRow({required this.item});

  final BudgetProgress item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RowHeader(item: item, amount: CurrencyFormatter.format(item.spent)),
        const SizedBox(height: AppSpacing.s6),
        Row(
          children: [
            Expanded(
              child: _Bar(
                id: item.categoryId,
                fraction: item.share / 100,
                color: AppColors.fromHex(item.colorHex),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              '${item.share.toStringAsFixed(1)}%',
              style: AppTextStyles.overlineSm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.id,
    required this.fraction,
    required this.color,
    this.pace,
  });

  final int id;
  final double fraction;
  final Color color;
  final double? pace;

  static const _markerWidth = 2.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: ValueKey('budget-bar-$id'),
      height: 9,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                top: 2,
                height: 5,
                child: ColoredBox(color: AppColors.border),
              ),
              Positioned(
                left: 0,
                top: 2,
                height: 5,
                width: width * fraction.clamp(0.0, 1.0),
                child: ColoredBox(
                  key: ValueKey('budget-fill-$id'),
                  color: color,
                ),
              ),
              if (pace case final position?)
                Positioned(
                  left: width * position.clamp(0.0, 1.0) - _markerWidth / 2,
                  top: 0,
                  bottom: 0,
                  width: _markerWidth,
                  child: ColoredBox(
                    key: ValueKey('budget-pace-$id'),
                    color: AppColors.textPrimary,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({
    required this.label,
    required this.expanded,
    required this.onTap,
  });

  final String label;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: AppTextStyles.overlineLg.copyWith(
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.s4),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: PixelExpandable.duration,
              curve: Curves.easeOut,
              child: const Icon(
                Pixel.chevrondown,
                size: AppSizing.iconSm,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
