import 'package:flutter/services.dart';

/// The number in [text] as typed or pasted: in any of the digits the app's
/// languages are written with, "," or "." before the decimals and the
/// thousands apart or not; null for no digit.
double? typedNumber(String text) => double.tryParse(_plain(text));

/// Lets nothing into a field that [typedNumber] would not read, or reads as
/// more than a workout could ever hold: a sign, letters, a seventh digit;
/// and no decimals unless [decimal].
class TypedNumberFormatter extends TextInputFormatter {
  const TypedNumberFormatter({required this.decimal});

  final bool decimal;

  static final _whole = RegExp(r'^\d{0,6}$');
  static final _decimal = RegExp(r'^\d{0,6}(\.\d*)?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => (decimal ? _decimal : _whole).hasMatch(_plain(newValue.text))
      ? newValue
      : oldValue;
}

/// The zeros of Arabic, Persian, Hindi, Thai and full-width digits.
const _zeros = [0x0660, 0x06F0, 0x0966, 0x0E50, 0xFF10];

final _apart = RegExp("[\\s'’٬]");
final _point = RegExp('[,٫]');

String _plain(String text) {
  final digits = String.fromCharCodes([
    for (final code in text.runes)
      switch (_zeros.where((zero) => code >= zero && code < zero + 10)) {
        final zeros when zeros.isNotEmpty => 0x30 + code - zeros.first,
        _ => code,
      },
  ]).replaceAll(_apart, '').replaceAll(_point, '.');
  // Of several, the last is before the decimals.
  final last = digits.lastIndexOf('.');
  return last < 0
      ? digits
      : digits.substring(0, last).replaceAll('.', '') + digits.substring(last);
}
