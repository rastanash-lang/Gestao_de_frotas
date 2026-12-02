import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';

class SemaforoBadge extends StatelessWidget {
  final String dataIso;
  final bool pago;
  final String? rotuloCustomizado;

  const SemaforoBadge({
    super.key,
    required this.dataIso,
    this.pago = false,
    this.rotuloCustomizado,
  });

  @override
  Widget build(BuildContext context) {
    final nivel = DateHelper.calcularUrgencia(dataIso, pago: pago);
    final texto = rotuloCustomizado ?? DateHelper.textoPrazo(dataIso, pago: pago);
    final corTexto = AppTheme.corTextoUrgencia(nivel);
    final corFundo = AppTheme.corFundoUrgencia(nivel);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: corFundo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: corTexto.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: corTexto,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              color: corTexto,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
