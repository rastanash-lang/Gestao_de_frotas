import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../repositories/configuracao_repository.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('gestao_frotas.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await ConfiguracaoRepository.criarTabela(db);
    }
    if (oldVersion < 3) {
      final cols = await db.rawQuery('PRAGMA table_info(veiculos)');
      final existentes = cols.map((c) => c['name'].toString()).toSet();

      if (!existentes.contains('capacidade')) {
        await db.execute(
          'ALTER TABLE veiculos ADD COLUMN capacidade INTEGER',
        );
      }
      if (!existentes.contains('valor_venal')) {
        await db.execute(
          'ALTER TABLE veiculos ADD COLUMN valor_venal REAL',
        );
      }
      if (!existentes.contains('uf_emplacamento')) {
        await db.execute(
          'ALTER TABLE veiculos ADD COLUMN uf_emplacamento TEXT',
        );
      }
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE veiculos (
        id TEXT PRIMARY KEY,
        placa TEXT UNIQUE NOT NULL,
        modelo TEXT NOT NULL,
        ano INTEGER NOT NULL,
        tipo TEXT NOT NULL,
        capacidade INTEGER,
        valor_venal REAL,
        uf_emplacamento TEXT,
        status TEXT NOT NULL,
        validade_tacografo TEXT,
        data_vistoria TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE motoristas (
        id TEXT PRIMARY KEY,
        nome TEXT NOT NULL,
        cpf TEXT UNIQUE NOT NULL,
        telefone TEXT NOT NULL,
        categoria_cnh TEXT NOT NULL,
        validade_cnh TEXT NOT NULL,
        validade_toxicologico TEXT,
        status TEXT NOT NULL,
        perfil_acesso TEXT NOT NULL DEFAULT 'motorista',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE vinculos (
        id TEXT PRIMARY KEY,
        veiculo_id TEXT NOT NULL,
        motorista_id TEXT NOT NULL,
        data_inicio TEXT NOT NULL,
        data_fim TEXT,
        ativo INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (veiculo_id) REFERENCES veiculos (id) ON DELETE CASCADE,
        FOREIGN KEY (motorista_id) REFERENCES motoristas (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE tributos (
        id TEXT PRIMARY KEY,
        veiculo_id TEXT NOT NULL,
        tipo_tributo TEXT NOT NULL,
        ano_exercicio INTEGER NOT NULL,
        total_parcelas INTEGER NOT NULL,
        valor_total REAL NOT NULL,
        status_geral TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (veiculo_id) REFERENCES veiculos (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE tributo_parcelas (
        id TEXT PRIMARY KEY,
        tributo_id TEXT NOT NULL,
        numero_parcela INTEGER NOT NULL,
        valor_parcela REAL NOT NULL,
        data_vencimento TEXT NOT NULL,
        data_pagamento TEXT,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (tributo_id) REFERENCES tributos (id) ON DELETE CASCADE
      )
    ''');

    // 6ª Tabela: Parâmetros de Conformidade
    await ConfiguracaoRepository.criarTabela(db);

    // Índices para consultas rápidas de dashboard e alertas
    await db.execute('CREATE INDEX idx_veiculos_placa ON veiculos(placa)');
    await db.execute('CREATE INDEX idx_motoristas_cpf ON motoristas(cpf)');
    await db.execute('CREATE INDEX idx_vinculos_ativo ON vinculos(veiculo_id, ativo)');
    await db.execute('CREATE INDEX idx_parcelas_vencimento ON tributo_parcelas(data_vencimento, status)');
  }

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }
}
