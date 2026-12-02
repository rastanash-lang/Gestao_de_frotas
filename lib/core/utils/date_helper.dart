import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class DateHelper {
  static final DateFormat _brFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _isoFormat = DateFormat('yyyy-MM-dd');

  /// Converte ISO (YYYY-MM-DD) para exibição brasileira (DD/MM/AAAA)
  static String isoParaBr(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '-';
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return _brFormat.format(parsed);
  }

  /// Converte DateTime para ISO (YYYY-MM-DD) sem componente de hora
  static String dateToIso(DateTime date) {
    return _isoFormat.format(DateTime(date.year, date.month, date.day));
  }

  /// Retorna data/hora atual em ISO-8601 completo para auditoria
  static String nowIsoTimestamp() {
    return DateTime.now().toIso8601String();
  }

  /// Calcula dias restantes até a data alvo (negativo = já venceu)
  static int diasRestantes(String isoDate) {
    final alvo = DateTime.tryParse(isoDate);
    if (alvo == null) return 0;

    final hoje = DateTime.now();
    final hojeZero = DateTime(hoje.year, hoje.month, hoje.day);
    final alvoZero = DateTime(alvo.year, alvo.month, alvo.day);

    return alvoZero.difference(hojeZero).inDays;
  }

  /// Verifica se a data já está vencida (menor que hoje)
  static bool estaVencido(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return false;
    return diasRestantes(isoDate) < 0;
  }

  /// Classifica o prazo conforme regra do Semáforo (30 / 15 / 7 dias)
  static NivelUrgencia calcularUrgencia(String isoDate, {bool pago = false}) {
    if (pago) return NivelUrgencia.verde;
    final dias = diasRestantes(isoDate);
    if (dias <= 7) return NivelUrgencia.vermelho;
    if (dias <= 30) return NivelUrgencia.amarelo;
    return NivelUrgencia.verde;
  }

  /// Texto amigável do prazo para exibição nos cards
  static String textoPrazo(String isoDate, {bool pago = false}) {
    if (pago) return 'Quitado';
    final dias = diasRestantes(isoDate);
    if (dias < 0) {
      final atraso = dias.abs();
      return atraso == 1 ? 'Venceu há 1 dia' : 'Venceu há $atraso dias';
    }
    if (dias == 0) return 'Vence hoje!';
    if (dias == 1) return 'Vence amanhã';
    return 'Vence em $dias dias';
  }
}
