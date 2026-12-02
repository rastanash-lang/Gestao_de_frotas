import 'package:intl/intl.dart';

class CurrencyHelper {
  static final NumberFormat _brlFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  static String formatar(double valor) {
    return _brlFormat.format(valor);
  }

  static double parse(String texto) {
    final limpo = texto
        .replaceAll('R\$', '')
        .replaceAll('.', '')
        .replaceAll(',', '.')
        .trim();
    return double.tryParse(limpo) ?? 0.0;
  }
}
