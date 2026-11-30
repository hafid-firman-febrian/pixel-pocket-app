import 'package:flutter/services.dart';

class ThousandsInputFormatter extends TextInputFormatter {
  const ThousandsInputFormatter({this.maxDigits = 12});

  final int maxDigits;

  static final _nonDigit = RegExp(r'[^0-9]');
  static final _leadingZeros = RegExp(r'^0+');

  static String digitsOf(String text) => text.replaceAll(_nonDigit, '');

  static String group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) buffer.write('.');
    }
    return buffer.toString();
  }

  static String normalize(String digits) {
    if (digits.isEmpty) return '';
    final stripped = digits.replaceFirst(_leadingZeros, '');
    return stripped.isEmpty ? '0' : stripped;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, newValue.text.length)
        : newValue.text.length;
    var digits = digitsOf(newValue.text);
    final digitsRight = digitsOf(newValue.text.substring(cursor)).length;
    var keepRight = digitsRight;

    final removedSeparatorOnly =
        newValue.text.length == oldValue.text.length - 1 &&
        oldValue.selection.isCollapsed &&
        digits == digitsOf(oldValue.text);
    if (removedSeparatorOnly) {
      final left = digits.length - digitsRight;
      final forward = oldValue.selection.extentOffset == cursor;
      if (forward && digitsRight > 0) {
        digits = digits.substring(0, left) + digits.substring(left + 1);
        keepRight = digitsRight - 1;
      } else if (!forward && left > 0) {
        digits = digits.substring(0, left - 1) + digits.substring(left);
      }
    }

    final normalized = normalize(digits);
    if (normalized.length > maxDigits) return oldValue;

    final text = group(normalized);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _offsetForDigitsRight(text, keepRight),
      ),
    );
  }

  static int _offsetForDigitsRight(String text, int digitsRight) {
    if (digitsRight <= 0) return text.length;
    var seen = 0;
    for (var i = text.length - 1; i >= 0; i--) {
      if (text.codeUnitAt(i) != 0x2E) seen++;
      if (seen == digitsRight) return i;
    }
    return 0;
  }
}
