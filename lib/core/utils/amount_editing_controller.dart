import 'package:flutter/widgets.dart';
import 'package:pixel_pocket/core/utils/thousands_input_formatter.dart';

class AmountEditingController extends TextEditingController {
  AmountEditingController({double? amount, this.maxDigits = 12})
    : _negative = amount != null && amount < 0,
      super(text: amount == null ? '' : _format(amount, maxDigits) ?? '');

  final int maxDigits;
  bool _negative;

  bool get isNegative => _negative;

  double get amount {
    final digits = ThousandsInputFormatter.digitsOf(text);
    if (digits.isEmpty) return 0;
    final value = double.parse(digits);
    return _negative ? -value : value;
  }

  double? get amountOrNull => text.trim().isEmpty ? null : amount;

  set amount(double value) {
    final formatted = _format(value, maxDigits);
    if (formatted == null) return;
    _negative = value < 0;
    _setText(formatted);
  }

  void add(double delta) {
    final next = amount + delta;
    amount = next < 0 ? 0 : next;
  }

  void appendThousand() {
    final digits = ThousandsInputFormatter.normalize(
      ThousandsInputFormatter.digitsOf(text),
    );
    if (digits.isEmpty || digits == '0') return;
    if (digits.length + 3 > maxDigits) return;
    _setText(ThousandsInputFormatter.group('${digits}000'));
  }

  void toggleSign() {
    _negative = !_negative;
    notifyListeners();
  }

  void _setText(String formatted) {
    value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static String? _format(double value, int maxDigits) {
    final digits = value.abs().round().toString();
    if (digits.length > maxDigits) return null;
    return ThousandsInputFormatter.group(digits);
  }
}
