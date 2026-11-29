import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/utils/thousands_input_formatter.dart';

const _formatter = ThousandsInputFormatter();

TextEditingValue _value(String text, int cursor) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: cursor),
);

TextEditingValue _edit(String oldText, int oldCursor, String newText, int newCursor) =>
    _formatter.formatEditUpdate(
      _value(oldText, oldCursor),
      _value(newText, newCursor),
    );

void main() {
  test('groups digits with dots while typing', () {
    final result = _edit('800.000', 7, '800.0000', 8);
    expect(result.text, '8.000.000');
    expect(result.selection.baseOffset, 9);
  });

  test('ignores characters that are not digits', () {
    expect(_edit('12', 2, '12a-3', 5).text, '123');
  });

  test('inserting in the middle keeps the cursor after the new digit', () {
    final result = _edit('1.250.000', 3, '1.2950.000', 4);
    expect(result.text, '12.950.000');
    expect(result.selection.baseOffset, 4);
    expect(result.text.substring(0, 4), '12.9');
  });

  test('deleting a digit in the middle keeps the cursor in place', () {
    final result = _edit('1.250.000', 4, '1.20.000', 3);
    expect(result.text, '120.000');
    expect(result.selection.baseOffset, 2);
  });

  test('backspace right after a dot deletes the digit before it', () {
    final result = _edit('1.250.000', 2, '1250.000', 1);
    expect(result.text, '250.000');
    expect(result.selection.baseOffset, 0);
  });

  test('forward delete right before a dot deletes the digit after it', () {
    final result = _edit('1.250.000', 1, '1250.000', 1);
    expect(result.text, '150.000');
    expect(result.selection.baseOffset, 1);
  });

  test('typing over the initial zero drops the leading zero', () {
    final result = _edit('0', 1, '05', 2);
    expect(result.text, '5');
    expect(result.selection.baseOffset, 1);
  });

  test('clearing every digit leaves the field empty', () {
    expect(_edit('5', 1, '', 0).text, '');
  });

  test('an edit past 12 digits is rejected', () {
    final result = _edit('999.999.999.999', 15, '999.999.999.9999', 16);
    expect(result.text, '999.999.999.999');
    expect(result.selection.baseOffset, 15);
  });

  test('12 digits are accepted', () {
    expect(_edit('99.999.999.999', 14, '99.999.999.9999', 15).text,
        '999.999.999.999');
  });
}
