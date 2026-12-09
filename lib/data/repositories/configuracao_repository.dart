import 'package:sqflite/sqflite.dart';

class ParametrosConformidade {
  final int diasAlertaAmarelo;
  final int diasAlertaVermelho;
  final int diasToleranciaCnh;
  final String categoriasToxicologico;
  final bool bloquearVinculoVencido;

  const ParametrosConformidade({
    this.diasAlertaAmarelo = 30,
    this.diasAlertaVermelho = 15,
    this.diasToleranciaCnh = 0,
    this.categoriasToxicologico = 'C,D,E',
    this.bloquearVinculoVencido = true,
  });

  List<String> get listaCategoriasToxicologico => categoriasToxicologico
      .split(',')
      .map((e) => e.trim().toUpperCase())
      .where((e) => e.isNotEmpty)
      .toList();

  ParametrosConformidade copyWith({
    int? diasAlertaAmarelo,
    int? diasAlertaVermelho,
    int? diasToleranciaCnh,
    String? categoriasToxicologico,
    bool? bloquearVinculoVencido,
  }) {
    return ParametrosConformidade(
      diasAlertaAmarelo: diasAlertaAmarelo ?? this.diasAlertaAmarelo,
      diasAlertaVermelho: diasAlertaVermelho ?? this.diasAlertaVermelho,
      diasToleranciaCnh: diasToleranciaCnh ?? this.diasToleranciaCnh,
      categoriasToxicologico:
          categoriasToxicologico ?? this.categoriasToxicologico,
      bloquearVinculoVencido:
          bloquearVinculoVencido ?? this.bloquearVinculoVencido,
    );
  }

  factory ParametrosConformidade.fromMap(Map<String, dynamic> map) {
    return ParametrosConformidade(
      diasAlertaAmarelo: (map['dias_alerta_amarelo'] as int?) ?? 30,
      diasAlertaVermelho: (map['dias_alerta_vermelho'] as int?) ?? 15,
      diasToleranciaCnh: (map['dias_tolerancia_cnh'] as int?) ?? 0,
      categoriasToxicologico:
          (map['categorias_toxicologico'] as String?) ?? 'C,D,E',
      bloquearVinculoVencido:
          (map['bloquear_vinculo_vencido'] as int? ?? 1) == 1,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': 1,
        'dias_alerta_amarelo': diasAlertaAmarelo,
        'dias_alerta_vermelho': diasAlertaVermelho,
        'dias_tolerancia_cnh': diasToleranciaCnh,
        'categorias_toxicologico': categoriasToxicologico,
        'bloquear_vinculo_vencido': bloquearVinculoVencido ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      };
}

class ConfiguracaoRepository {
  final Future<Database> Function() getDatabase;

  static ParametrosConformidade atual = const ParametrosConformidade();

  ConfiguracaoRepository(this.getDatabase);

  static Future<void> criarTabela(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS configuracoes_conformidade (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        dias_alerta_amarelo INTEGER NOT NULL DEFAULT 30,
        dias_alerta_vermelho INTEGER NOT NULL DEFAULT 15,
        dias_tolerancia_cnh INTEGER NOT NULL DEFAULT 0,
        categorias_toxicologico TEXT NOT NULL DEFAULT 'C,D,E',
        bloquear_vinculo_vencido INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.insert(
      'configuracoes_conformidade',
      const ParametrosConformidade().toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<ParametrosConformidade> carregar() async {
    final db = await getDatabase();
    await criarTabela(db);
    final rows = await db.query(
      'configuracoes_conformidade',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      atual = ParametrosConformidade.fromMap(rows.first);
    }
    return atual;
  }

  Future<void> salvar(ParametrosConformidade params) async {
    final db = await getDatabase();
    await criarTabela(db);
    await db.insert(
      'configuracoes_conformidade',
      params.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    atual = params;
  }
}
