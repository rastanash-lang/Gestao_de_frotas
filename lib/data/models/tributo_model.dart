class TributoParcelaModel {
  final String id;
  final String tributoId;
  final int numeroParcela;
  final double valorParcela;
  final String dataVencimento;
  final String? dataPagamento;
  final String status;
  final String createdAt;
  final String updatedAt;
  final int syncStatus;

  // Campos opcionais de apoio para listagens financeiras
  final String? tipoTributo;
  final int? anoExercicio;
  final String? placaVeiculo;
  final String? modeloVeiculo;

  TributoParcelaModel({
    required this.id,
    required this.tributoId,
    required this.numeroParcela,
    required this.valorParcela,
    required this.dataVencimento,
    this.dataPagamento,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 0,
    this.tipoTributo,
    this.anoExercicio,
    this.placaVeiculo,
    this.modeloVeiculo,
  });

  bool get isPago => status == 'Pago';

  TributoParcelaModel copyWith({
    String? id,
    String? tributoId,
    int? numeroParcela,
    double? valorParcela,
    String? dataVencimento,
    String? dataPagamento,
    String? status,
    String? createdAt,
    String? updatedAt,
    int? syncStatus,
    String? tipoTributo,
    int? anoExercicio,
    String? placaVeiculo,
    String? modeloVeiculo,
  }) {
    return TributoParcelaModel(
      id: id ?? this.id,
      tributoId: tributoId ?? this.tributoId,
      numeroParcela: numeroParcela ?? this.numeroParcela,
      valorParcela: valorParcela ?? this.valorParcela,
      dataVencimento: dataVencimento ?? this.dataVencimento,
      dataPagamento: dataPagamento ?? this.dataPagamento,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      tipoTributo: tipoTributo ?? this.tipoTributo,
      anoExercicio: anoExercicio ?? this.anoExercicio,
      placaVeiculo: placaVeiculo ?? this.placaVeiculo,
      modeloVeiculo: modeloVeiculo ?? this.modeloVeiculo,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tributo_id': tributoId,
      'numero_parcela': numeroParcela,
      'valor_parcela': valorParcela,
      'data_vencimento': dataVencimento,
      'data_pagamento': dataPagamento,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory TributoParcelaModel.fromMap(Map<String, dynamic> map) {
    return TributoParcelaModel(
      id: map['id'] as String,
      tributoId: map['tributo_id'] as String,
      numeroParcela: (map['numero_parcela'] as num).toInt(),
      valorParcela: (map['valor_parcela'] as num).toDouble(),
      dataVencimento: map['data_vencimento'] as String,
      dataPagamento: map['data_pagamento'] as String?,
      status: map['status'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      syncStatus: (map['sync_status'] as num?)?.toInt() ?? 0,
      tipoTributo: map['tipo_tributo'] as String?,
      anoExercicio: (map['ano_exercicio'] as num?)?.toInt(),
      placaVeiculo: map['placa_veiculo'] as String?,
      modeloVeiculo: map['modelo_veiculo'] as String?,
    );
  }
}

class TributoModel {
  final String id;
  final String veiculoId;
  final String tipoTributo;
  final int anoExercicio;
  final int totalParcelas;
  final double valorTotal;
  final String statusGeral;
  final String createdAt;
  final String updatedAt;
  final int syncStatus;
  final List<TributoParcelaModel> parcelas;

  TributoModel({
    required this.id,
    required this.veiculoId,
    required this.tipoTributo,
    required this.anoExercicio,
    required this.totalParcelas,
    required this.valorTotal,
    required this.statusGeral,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 0,
    this.parcelas = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'veiculo_id': veiculoId,
      'tipo_tributo': tipoTributo,
      'ano_exercicio': anoExercicio,
      'total_parcelas': totalParcelas,
      'valor_total': valorTotal,
      'status_geral': statusGeral,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory TributoModel.fromMap(
    Map<String, dynamic> map, {
    List<TributoParcelaModel> parcelas = const [],
  }) {
    return TributoModel(
      id: map['id'] as String,
      veiculoId: map['veiculo_id'] as String,
      tipoTributo: map['tipo_tributo'] as String,
      anoExercicio: (map['ano_exercicio'] as num).toInt(),
      totalParcelas: (map['total_parcelas'] as num).toInt(),
      valorTotal: (map['valor_total'] as num).toDouble(),
      statusGeral: map['status_geral'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      syncStatus: (map['sync_status'] as num?)?.toInt() ?? 0,
      parcelas: parcelas,
    );
  }
}
