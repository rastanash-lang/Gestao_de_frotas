class VeiculoModel {
  final String id;
  final String placa;
  final String modelo;
  final int ano;
  final String tipo;
  final int? capacidade;
  final double? valorVenal;
  final String? ufEmplacamento;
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
    this.capacidade,
    this.valorVenal,
    this.ufEmplacamento,
    required this.status,
    this.validadeTacografo,
    required this.dataVistoria,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 0,
  });

  int get anosDeUso {
    final diff = DateTime.now().year - ano;
    return diff < 0 ? 0 : diff;
  }

  String get textoAnosDeUso {
    final anos = anosDeUso;
    if (anos == 0) return '0 anos (novo)';
    if (anos == 1) return '1 ano de uso';
    return '$anos anos de uso';
  }

  VeiculoModel copyWith({
    String? id,
    String? placa,
    String? modelo,
    int? ano,
    String? tipo,
    int? capacidade,
    bool limparCapacidade = false,
    double? valorVenal,
    bool limparValorVenal = false,
    String? ufEmplacamento,
    bool limparUfEmplacamento = false,
    String? status,
    String? validadeTacografo,
    bool limparValidadeTacografo = false,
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
      capacidade: limparCapacidade ? null : (capacidade ?? this.capacidade),
      valorVenal: limparValorVenal ? null : (valorVenal ?? this.valorVenal),
      ufEmplacamento: limparUfEmplacamento
          ? null
          : (ufEmplacamento ?? this.ufEmplacamento),
      status: status ?? this.status,
      validadeTacografo: limparValidadeTacografo
          ? null
          : (validadeTacografo ?? this.validadeTacografo),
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
      'capacidade': capacidade,
      'valor_venal': valorVenal,
      'uf_emplacamento': ufEmplacamento,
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
      capacidade: (map['capacidade'] as num?)?.toInt(),
      valorVenal: (map['valor_venal'] as num?)?.toDouble(),
      ufEmplacamento: map['uf_emplacamento'] as String?,
      status: map['status'] as String,
      validadeTacografo: map['validade_tacografo'] as String?,
      dataVistoria: map['data_vistoria'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      syncStatus: (map['sync_status'] as num?)?.toInt() ?? 0,
    );
  }
}
