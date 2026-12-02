class VinculoModel {
  final String id;
  final String veiculoId;
  final String motoristaId;
  final String dataInicio;
  final String? dataFim;
  final int ativo;
  final String createdAt;
  final String updatedAt;
  final int syncStatus;

  // Campos opcionais de apoio para exibição em joins
  final String? placaVeiculo;
  final String? modeloVeiculo;
  final String? nomeMotorista;

  VinculoModel({
    required this.id,
    required this.veiculoId,
    required this.motoristaId,
    required this.dataInicio,
    this.dataFim,
    this.ativo = 1,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 0,
    this.placaVeiculo,
    this.modeloVeiculo,
    this.nomeMotorista,
  });

  bool get isAtivo => ativo == 1;

  VinculoModel copyWith({
    String? id,
    String? veiculoId,
    String? motoristaId,
    String? dataInicio,
    String? dataFim,
    int? ativo,
    String? createdAt,
    String? updatedAt,
    int? syncStatus,
    String? placaVeiculo,
    String? modeloVeiculo,
    String? nomeMotorista,
  }) {
    return VinculoModel(
      id: id ?? this.id,
      veiculoId: veiculoId ?? this.veiculoId,
      motoristaId: motoristaId ?? this.motoristaId,
      dataInicio: dataInicio ?? this.dataInicio,
      dataFim: dataFim ?? this.dataFim,
      ativo: ativo ?? this.ativo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      placaVeiculo: placaVeiculo ?? this.placaVeiculo,
      modeloVeiculo: modeloVeiculo ?? this.modeloVeiculo,
      nomeMotorista: nomeMotorista ?? this.nomeMotorista,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'veiculo_id': veiculoId,
      'motorista_id': motoristaId,
      'data_inicio': dataInicio,
      'data_fim': dataFim,
      'ativo': ativo,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory VinculoModel.fromMap(Map<String, dynamic> map) {
    return VinculoModel(
      id: map['id'] as String,
      veiculoId: map['veiculo_id'] as String,
      motoristaId: map['motorista_id'] as String,
      dataInicio: map['data_inicio'] as String,
      dataFim: map['data_fim'] as String?,
      ativo: (map['ativo'] as num?)?.toInt() ?? 1,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      syncStatus: (map['sync_status'] as num?)?.toInt() ?? 0,
      placaVeiculo: map['placa_veiculo'] as String?,
      modeloVeiculo: map['modelo_veiculo'] as String?,
      nomeMotorista: map['nome_motorista'] as String?,
    );
  }
}
