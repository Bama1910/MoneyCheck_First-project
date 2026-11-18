import 'package:flutter/services.dart';

/// Memformat input angka menjadi pemisah ribuan, mis. `100000` -> `100.000`.
class ThousandsSeparatorFormatter extends TextInputFormatter {
  final int maxDigits;

  const ThousandsSeparatorFormatter({this.maxDigits = 12});

  static String format(String raw, {int maxDigits = 12}) {
    
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    final limited =
        digits.length > maxDigits ? digits.substring(0, maxDigits) : digits;
    final buffer = StringBuffer();
    for (var index = 0; index < limited.length; index++) {
      if (index > 0 && (limited.length - index) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(limited[index]);
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = format(newValue.text, maxDigits: maxDigits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
