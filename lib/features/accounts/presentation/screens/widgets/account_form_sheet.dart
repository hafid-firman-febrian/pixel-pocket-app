import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/core/error/failure.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/core/theme/app_spacing.dart';
import 'package:pixel_pocket/core/theme/app_text_style.dart';
import 'package:pixel_pocket/core/utils/amount_editing_controller.dart';
import 'package:pixel_pocket/core/widgets/pixel_amount_field.dart';
import 'package:pixel_pocket/core/widgets/pixel_bottom_sheet.dart';
import 'package:pixel_pocket/core/widgets/pixel_button.dart';
import 'package:pixel_pocket/core/widgets/pixel_color_picker.dart';
import 'package:pixel_pocket/core/widgets/pixel_field_label.dart';
import 'package:pixel_pocket/core/widgets/pixel_snack_bar.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_brand_colors.dart';
import 'package:pixel_pocket/features/accounts/domain/models/account_model.dart';
import 'package:pixel_pocket/features/accounts/presentation/controllers/account_controller.dart';

class AccountFormSheet extends ConsumerStatefulWidget {
  const AccountFormSheet({super.key, this.existing});

  final AccountModel? existing;

  bool get isEditing => existing != null;

  static Future<bool?> show(BuildContext context, {AccountModel? existing}) {
    return showPixelBottomSheet<bool>(
      context: context,
      builder: (_) => AccountFormSheet(existing: existing),
    );
  }

  @override
  ConsumerState<AccountFormSheet> createState() => _AccountFormSheetState();
}

class _AccountFormSheetState extends ConsumerState<AccountFormSheet> {
  static const _palette = [...accountBrandPalette, ...pixelColorPalette];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final AmountEditingController _openingController;

  late String _color;
  late bool _colorPicked;
  late bool _isSavings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController.text = existing?.name ?? '';
    _color = existing?.color ?? pixelColorPalette.first;
    _colorPicked = existing != null;
    _isSavings = existing?.isSavings ?? false;
    _openingController = AmountEditingController(
      amount: existing?.openingBalance ?? 0,
    );
  }

  void _onNameChanged(String name) {
    if (_colorPicked) return;
    setState(() => _color = brandColorFor(name) ?? pixelColorPalette.first);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(accountControllerProvider);
    final name = _nameController.text.trim();
    final opening = _openingController.amount;
    try {
      final existing = widget.existing;
      if (existing != null) {
        await controller.update(
          id: existing.id,
          name: name,
          color: _color,
          openingBalance: opening,
          isSavings: _isSavings,
        );
      } else {
        await controller.create(
          name: name,
          color: _color,
          openingBalance: opening,
          isSavings: _isSavings,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = e is Failure ? e.message : 'Failed to save account';
      messenger.showPixelSnackBar(message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelBottomSheetFrame(
      title: widget.isEditing ? 'EDIT ACCOUNT' : 'NEW ACCOUNT',
      child: SingleChildScrollView(
        padding: AppSpacing.form,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PixelFieldLabel('NAME'),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                onChanged: _onNameChanged,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: AppSpacing.section),
              const PixelFieldLabel('OPENING BALANCE'),
              PixelAmountField(
                controller: _openingController,
                allowNegative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              const PixelFieldLabel('COLOR'),
              PixelColorPicker(
                palette: _palette,
                selected: _color,
                onChanged: (hex) => setState(() {
                  _color = hex;
                  _colorPicked = true;
                }),
              ),
              const SizedBox(height: AppSpacing.section),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Savings account',
                      style: AppTextStyles.bodyNormal,
                    ),
                  ),
                  Switch(
                    value: _isSavings,
                    onChanged: (value) => setState(() => _isSavings = value),
                    activeThumbColor: AppColors.primary,
                    activeTrackColor: AppColors.primary.withValues(alpha: 0.35),
                    inactiveThumbColor: AppColors.textMuted,
                    inactiveTrackColor: AppColors.surfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s24),
              PixelButton(
                label: widget.isEditing ? 'SAVE CHANGES' : 'SAVE ACCOUNT',
                isFullWidth: true,
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.s12),
              PixelButton(
                label: 'CANCEL',
                variant: PixelButtonVariant.secondary,
                isFullWidth: true,
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
