import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/core/theme/app_spacing.dart';
import 'package:pixel_pocket/core/utils/currency_formatter.dart';
import 'package:pixel_pocket/core/widgets/pixel_button.dart';
import 'package:pixel_pocket/features/transactions/presentation/states/transaction_state.dart';

class AmountSuggestionChips extends ConsumerWidget {
  const AmountSuggestionChips({
    super.key,
    required this.type,
    required this.onSelected,
  });

  final String type;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amounts =
        ref.watch(frequentAmountsProvider(type)).valueOrNull ?? const [];
    if (amounts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s6),
      child: Wrap(
        spacing: AppSpacing.s6,
        runSpacing: AppSpacing.s6,
        children: [
          for (final amount in amounts)
            PixelButton(
              label: CurrencyFormatter.input(amount),
              variant: PixelButtonVariant.surface,
              size: PixelButtonSize.sm,
              onPressed: () => onSelected(amount),
            ),
        ],
      ),
    );
  }
}
