import 'package:flutter/material.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/core/theme/app_spacing.dart';
import 'package:pixel_pocket/core/theme/app_text_style.dart';
import 'package:pixel_pocket/core/utils/amount_editing_controller.dart';
import 'package:pixel_pocket/core/utils/thousands_input_formatter.dart';
import 'package:pixel_pocket/core/widgets/pixel_button.dart';
import 'package:pixelarticons/pixel.dart';

class PixelAmountField extends StatefulWidget {
  const PixelAmountField({
    super.key,
    required this.controller,
    this.allowNegative = false,
    this.showClear = false,
    this.validator,
  });

  final AmountEditingController controller;
  final bool allowNegative;
  final bool showClear;
  final FormFieldValidator<String>? validator;

  @override
  State<PixelAmountField> createState() => _PixelAmountFieldState();
}

class _PixelAmountFieldState extends State<PixelAmountField> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, _focusNode]),
      builder: (context, _) {
        final editing = _focusNode.hasFocus;
        final field = TextFormField(
          controller: controller,
          focusNode: _focusNode,
          keyboardType: TextInputType.number,
          inputFormatters: [
            ThousandsInputFormatter(maxDigits: controller.maxDigits),
          ],
          style: AppTextStyles.numericMd,
          validator: widget.validator,
          decoration: InputDecoration(
            prefixText: controller.isNegative ? '-Rp ' : 'Rp ',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s12,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 34,
              minHeight: 34,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (editing)
                  _SuffixTap(
                    onTap: controller.appendThousand,
                    child: Text(
                      '000',
                      style: AppTextStyles.overlineLg.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (widget.showClear && controller.amount != 0)
                  _SuffixTap(
                    onTap: () => controller.amount = 0,
                    child: const Icon(
                      Pixel.close,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        );
        if (!widget.allowNegative) return field;
        return Row(
          children: [
            PixelButton(
              label: '+/-',
              size: PixelButtonSize.sm,
              variant: controller.isNegative
                  ? PixelButtonVariant.expense
                  : PixelButtonVariant.surface,
              onPressed: controller.toggleSign,
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(child: field),
          ],
        );
      },
    );
  }
}

class _SuffixTap extends StatelessWidget {
  const _SuffixTap({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8,
          vertical: AppSpacing.s8,
        ),
        child: child,
      ),
    );
  }
}
