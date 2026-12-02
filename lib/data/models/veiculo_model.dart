class VeiculoModel {
  final String id;
  final String placa;
  final String modelo;
  final int ano;
  final String tipo;
  final String status;
  final String? validadeTacografo;
  final String dataVistoria;
  final String createdAt;
  final String updatedAt;
  final int syncStatus;

  VeiculoModel({
    required this.id,
    required this.placa,
    required this.modelo,
    required this.ano,
    required this.tipo,
    required this.status,
    this.validadeTacografo,
    required this.dataVistoria,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 0,
  });

  VeiculoModel copyWith({
    String? id,
    String? placa,
    String? modelo,
    int? ano,
    String? tipo,
    String? status,
    String? validadeTacografo,
    String? dataVistoria,
    String? createdAt,
    String? updatedAt,
    int? syncStatus,
  }) {
    return VeiculoModel(
      id: id ?? this.id,
      placa: placa ?? this.placa,
      modelo: modelo ?? this.modelo,
      ano: ano ?? this.ano,
      tipo: tipo ?? this.tipo,
      status: status ?? this.status,
      validadeTacografo: validadeTacografo ?? this.validadeTacografo,
      dataVistoria: dataVistoria ?? this.dataVistoria,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'placa': placa,
      'modelo': modelo,
      'ano': ano,
      'tipo': tipo,
      'status': status,
      'validade_tacografo': validadeTacografo,
      'data_vistoria': dataVistoria,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory VeiculoModel.fromMap(Map<String, dynamic> map) {
    return VeiculoModel(
      id: map['id'] as String,
      placa: map['placa'] as String,
      modelo: map['modelo'] as String,
      ano: (map['ano'] as num).toInt(),
      tipo: map['tipo'] as String,
      status: map['status'] as String,
      validadeTacografo: map['validade_tacografo'] as String?,
      dataVistoria: map['data_vistoria'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      syncStatus: (map['sync_status'] as num?)?.toInt() ?? 0,
    );
  }
}
