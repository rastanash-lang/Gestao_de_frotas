class MotoristaModel {
  final String id;
  final String nome;
  final String cpf;
  final String telefone;
  final String categoriaCnh;
  final String validadeCnh;
  final String? validadeToxicologico;
  final String status;
  final String perfilAcesso;
  final String createdAt;
  final String updatedAt;
  final int syncStatus;

  MotoristaModel({
    required this.id,
    required this.nome,
    required this.cpf,
    required this.telefone,
    required this.categoriaCnh,
    required this.validadeCnh,
    this.validadeToxicologico,
    required this.status,
    this.perfilAcesso = 'motorista',
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 0,
  });

  bool get exigeToxicologico =>
      categoriaCnh == 'C' || categoriaCnh == 'D' || categoriaCnh == 'E';

  MotoristaModel copyWith({
    String? id,
    String? nome,
    String? cpf,
    String? telefone,
    String? categoriaCnh,
    String? validadeCnh,
    String? validadeToxicologico,
    String? status,
    String? perfilAcesso,
    String? createdAt,
    String? updatedAt,
    int? syncStatus,
  }) {
    return MotoristaModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      cpf: cpf ?? this.cpf,
      telefone: telefone ?? this.telefone,
      categoriaCnh: categoriaCnh ?? this.categoriaCnh,
      validadeCnh: validadeCnh ?? this.validadeCnh,
      validadeToxicologico: validadeToxicologico ?? this.validadeToxicologico,
      status: status ?? this.status,
      perfilAcesso: perfilAcesso ?? this.perfilAcesso,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'cpf': cpf,
      'telefone': telefone,
      'categoria_cnh': categoriaCnh,
      'validade_cnh': validadeCnh,
      'validade_toxicologico': validadeToxicologico,
      'status': status,
      'perfil_acesso': perfilAcesso,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory MotoristaModel.fromMap(Map<String, dynamic> map) {
    return MotoristaModel(
      id: map['id'] as String,
      nome: map['nome'] as String,
      cpf: map['cpf'] as String,
      telefone: map['telefone'] as String,
      categoriaCnh: map['categoria_cnh'] as String,
      validadeCnh: map['validade_cnh'] as String,
      validadeToxicologico: map['validade_toxicologico'] as String?,
      status: map['status'] as String,
      perfilAcesso: (map['perfil_acesso'] as String?) ?? 'motorista',
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      syncStatus: (map['sync_status'] as num?)?.toInt() ?? 0,
    );
  }
}
