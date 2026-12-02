import '../../core/theme/app_theme.dart';

enum CategoriaAlerta { cnh, toxicologico, tacografo, vistoria, tributo }

class AlertaItemModel {
  final String id;
  final String titulo;
  final String subtitulo;
  final String dataVencimento;
  final int diasRestantes;
  final NivelUrgencia urgencia;
  final CategoriaAlerta categoria;
  final String referenciaId;

  AlertaItemModel({
    required this.id,
    required this.titulo,
    required this.subtitulo,
    required this.dataVencimento,
    required this.diasRestantes,
    required this.urgencia,
    required this.categoria,
    required this.referenciaId,
  });
}
