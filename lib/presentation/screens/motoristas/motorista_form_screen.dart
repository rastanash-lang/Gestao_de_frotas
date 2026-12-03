import 'package:flutter/services.dart';

class CpfInputFormatter extends TextInputFormatter {
  static const int _maxDigits = 11;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Extrai apenas dígitos do novo valor
    final newRawDigits = newValue.text.replaceAll(RegExp(r'\D'), '');

    // Se ultrapassar 11 dígitos, bloqueia a alteração mantendo o estado anterior
    if (newRawDigits.length > _maxDigits) {
      return oldValue;
    }

    final formattedText = _formatCpf(newRawDigits);

    // 2. Calcula quantos dígitos existiam antes do cursor no novo texto
    final selectionOffset = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = newValue.text
        .substring(0, selectionOffset)
        .replaceAll(RegExp(r'\D'), '')
        .length;

    // 3. Reposiciona o cursor logo após o mesmo número de dígitos no texto formatado
    final newCursorOffset = _cursorOffsetForDigitCount(
      formattedText,
      digitsBeforeCursor,
    );

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: newCursorOffset),
      composing: TextRange.empty,
    );
  }

  String _formatCpf(String digits) {
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i == 3 || i == 6) {
        buffer.write('.');
      } else if (i == 9) {
        buffer.write('-');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  int _cursorOffsetForDigitCount(String formatted, int digitCount) {
    if (digitCount <= 0) return 0;

    int seenDigits = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (RegExp(r'\d').hasMatch(formatted[i])) {
        seenDigits++;
        if (seenDigits == digitCount) {
          return i + 1;
        }
      }
    }
    return formatted.length;
  }
}
