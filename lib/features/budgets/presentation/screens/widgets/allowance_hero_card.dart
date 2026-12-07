import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixel_pocket/core/router/app_router.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/core/theme/app_spacing.dart';
import 'package:pixel_pocket/core/theme/app_text_style.dart';
import 'package:pixel_pocket/core/utils/currency_formatter.dart';
import 'package:pixel_pocket/core/widgets/pixel_button.dart';
import 'package:pixel_pocket/core/widgets/pixel_card.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixelarticons/pixel.dart';
import 'package:skeletonizer/skeletonizer.dart';

const _mask = 'Rp ******';

String _signed(double amount) {
  final formatted = CurrencyFormatter.format(amount);
  return amount < 0 ? '-$formatted' : formatted;
}

String _days(int count) => count == 1 ? '1 day' : '$count days';

class AllowanceHeroCard extends ConsumerWidget {
  const AllowanceHeroCard({super.key, required this.allowance});

  final DailyAllowance allowance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: PixelCard(
        elevated: true,
        padding: AppSpacing.card,
        child: allowance.mode == AllowanceMode.noPeriod
            ? const _NoPeriod()
            : _Content(
                allowance: allowance,
                hidden: ref.watch(balanceHiddenProvider),
                onToggle: () => ref
                    .read(balanceHiddenProvider.notifier)
                    .update((hidden) => !hidden),
              ),
      ),
    );
  }
}

class AllowanceHeroSkeleton extends StatelessWidget {
  const AllowanceHeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Skeletonizer(
      child: AllowanceHeroCard(
        allowance: DailyAllowance(
          mode: AllowanceMode.current,
          daysLeft: 30,
          totalDays: 30,
          dayIndex: 1,
          perDay: 100000,
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.allowance,
    required this.hidden,
    required this.onToggle,
  });

  final DailyAllowance allowance;
  final bool hidden;
  final VoidCallback onToggle;

  bool get _isAllPeriods => allowance.mode == AllowanceMode.allPeriods;

  bool get _showsSavings =>
      !_isAllPeriods &&
      (allowance.savingsTarget > 0 || allowance.savedNet > 0);

  bool get _isOverNow =>
      allowance.mode == AllowanceMode.current && allowance.isOver;

  String get _title => switch (allowance.mode) {
    _ when _isOverNow => 'OVER BUDGET',
    AllowanceMode.current => "TODAY'S ALLOWANCE",
    AllowanceMode.upcoming => 'DAILY ALLOWANCE',
    AllowanceMode.past => 'AVERAGE SPENDING',
    _ => 'BALANCE · ALL PERIODS',
  };

  String get _headline {
    if (_isAllPeriods) {
      return hidden ? _mask : _signed(allowance.remaining);
    }
    if (_isOverNow) {
      return 'Over by ${CurrencyFormatter.format(allowance.remaining)}';
    }
    return '${CurrencyFormatter.format(allowance.perDay ?? 0)} / day';
  }

  bool get _headlineWarns =>
      _isOverNow || (_isAllPeriods && !hidden && allowance.isOver);

  String get _remainingText {
    if (hidden) return '$_mask left';
    final amount = CurrencyFormatter.format(allowance.remaining);
    return allowance.isOver ? 'over by $amount' : '$amount left';
  }

  String get _subline => switch (allowance.mode) {
    _ when _isOverNow => '${_days(allowance.daysLeft)} left',
    AllowanceMode.current =>
      '${_days(allowance.daysLeft)} left · $_remainingText',
    _ => '${_days(allowance.totalDays)} · $_remainingText',
  };

  @override
  Widget build(BuildContext context) {
    final sublineWarns =
        !hidden && allowance.isOver && allowance.mode != AllowanceMode.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Skeleton.keep(
                child: Text(
                  _title,
                  style: AppTextStyles.bodyNormal.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            Skeleton.keep(
              child: InkWell(
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  child: Icon(
                    hidden ? Pixel.eyeclosed : Pixel.eye,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(
          _headline,
          style: AppTextStyles.numericXl.copyWith(
            color: _headlineWarns ? AppColors.expense : AppColors.textPrimary,
          ),
        ),
        if (!_isAllPeriods) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(
            _subline,
            style: AppTextStyles.bodyNormal.copyWith(
              color: sublineWarns ? AppColors.expense : AppColors.textSecondary,
            ),
          ),
        ],
        if (allowance.mode == AllowanceMode.current) ...[
          const SizedBox(height: AppSpacing.item),
          _DayBar(allowance: allowance),
        ],
        const SizedBox(height: AppSpacing.item),
        const Skeleton.keep(child: Divider(color: AppColors.border)),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            Expanded(
              child: _Total(
                label: 'INCOME',
                color: AppColors.income,
                value: allowance.income,
                hidden: hidden,
              ),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: _Total(
                label: 'EXPENSE',
                color: AppColors.expense,
                value: allowance.spent,
                hidden: hidden,
              ),
            ),
          ],
        ),
        if (_showsSavings) ...[
          const SizedBox(height: AppSpacing.s8),
          const Skeleton.keep(child: Divider(color: AppColors.border)),
          const SizedBox(height: AppSpacing.s8),
          _SavingsRow(allowance: allowance, hidden: hidden),
        ],
      ],
    );
  }
}

class _SavingsRow extends StatelessWidget {
  const _SavingsRow({required this.allowance, required this.hidden});

  final DailyAllowance allowance;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final target = allowance.savingsTarget;
    final saved = allowance.savedNet < 0 ? 0.0 : allowance.savedNet;
    final reached = target > 0 && saved >= target;
    String amount(double value) =>
        hidden ? _mask : CurrencyFormatter.format(value);
    final text = target > 0
        ? '${amount(saved)} of ${amount(target)}'
        : amount(saved);
    return Row(
      children: [
        Skeleton.keep(
          child: Text('SAVINGS', style: AppTextStyles.overlineSm),
        ),
        const SizedBox(width: AppSpacing.s16),
        Expanded(
          child: Text(
            text,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyNormal.copyWith(
              color: reached ? AppColors.income : AppColors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.allowance});

  final DailyAllowance allowance;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'Day ${allowance.dayIndex} of ${allowance.totalDays}',
          style: AppTextStyles.overlineSm.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        SizedBox(
          width: double.infinity,
          height: 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.border),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: allowance.elapsed.clamp(0.0, 1.0),
                child: const ColoredBox(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.label,
    required this.color,
    required this.value,
    required this.hidden,
  });

  final String label;
  final Color color;
  final double value;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton.keep(
          child: Row(
            children: [
              Container(width: 10, height: 10, color: color),
              const SizedBox(width: AppSpacing.s4),
              Text(label, style: AppTextStyles.overlineSm),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          hidden ? _mask : CurrencyFormatter.format(value),
          style: AppTextStyles.bodyNormal.copyWith(
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _NoPeriod extends StatelessWidget {
  const _NoPeriod();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'No salary period covers today. Create one to see how much you can '
          'spend per day.',
          style: AppTextStyles.bodyNormal,
        ),
        const SizedBox(height: AppSpacing.section),
        PixelButton(
          label: 'SET UP PERIOD',
          icon: Pixel.calendar,
          isFullWidth: true,
          onPressed: () => context.go(AppRoutes.settings),
        ),
      ],
    );
  }
}
