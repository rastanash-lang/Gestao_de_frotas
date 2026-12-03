import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/validators.dart';
import '../database/database_helper.dart';
import '../models/veiculo_model.dart';

class VeiculoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<List<VeiculoModel>> listarTodos({
    String? busca,
    String? statusFiltro,
  }) async {
    final db = await _dbHelper.database;
    final whereClauses = <String>[];
    final args = <dynamic>[];

    if (statusFiltro != null && statusFiltro.isNotEmpty && statusFiltro != 'Todos') {
      whereClauses.add('status = ?');
      args.add(statusFiltro);
    }

    if (busca != null && busca.trim().isNotEmpty) {
      final termo = '%${busca.trim().toUpperCase()}%';
      whereClauses.add('(UPPER(placa) LIKE ? OR UPPER(modelo) LIKE ?)');
      args.addAll([termo, termo]);
    }

    final rows = await db.query(
      'veiculos',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'placa ASC',
    );

    return rows.map(VeiculoModel.fromMap).toList();
  }

  Future<VeiculoModel?> buscarPorId(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'veiculos',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return VeiculoModel.fromMap(rows.first);
  }

  Future<VeiculoModel?> buscarPorPlaca(String placa) async {
    final db = await _dbHelper.database;
    final placaLimpa = Validators.normalizarPlaca(placa);
    final rows = await db.query(
      'veiculos',
      where: 'placa = ?',
      whereArgs: [placaLimpa],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return VeiculoModel.fromMap(rows.first);
  }

  Future<VeiculoModel> salvar(
    VeiculoModel veiculo, {
    bool ignorarDuplicadoPorId = false,
  }) async {
    final db = await _dbHelper.database;
    final now = DateHelper.nowIsoTimestamp();
    final placaLimpa = Validators.normalizarPlaca(veiculo.placa);

    final existentePlaca = await buscarPorPlaca(placaLimpa);
    if (existentePlaca != null && existentePlaca.id != veiculo.id) {
      throw Exception('Já existe um veículo cadastrado com a placa $placaLimpa.');
    }

    if (veiculo.id.isNotEmpty) {
      final existenteId = await buscarPorId(veiculo.id);
      if (existenteId != null && ignorarDuplicadoPorId) {
        return existenteId;
      }
    }

    final ehNovo = veiculo.id.isEmpty;
    final registro = veiculo.copyWith(
      id: ehNovo ? _uuid.v4() : veiculo.id,
      placa: placaLimpa,
      createdAt: ehNovo ? now : veiculo.createdAt,
      updatedAt: now,
      syncStatus: 0,
    );

    await db.insert(
      'veiculos',
      registro.toMap(),
      conflictAlgorithm:
          ignorarDuplicadoPorId ? ConflictAlgorithm.ignore : ConflictAlgorithm.abort,
    );

    return registro;
  }

  Future<VeiculoModel> atualizar(VeiculoModel veiculo) async {
    final db = await _dbHelper.database;
    final placaLimpa = Validators.normalizarPlaca(veiculo.placa);

    final existente = await buscarPorPlaca(placaLimpa);
    if (existente != null && existente.id != veiculo.id) {
      throw Exception('Já existe outro veículo com a placa $placaLimpa.');
    }

    final atualizado = veiculo.copyWith(
      placa: placaLimpa,
      updatedAt: DateHelper.nowIsoTimestamp(),
      syncStatus: 0,
    );

    await db.update(
      'veiculos',
      atualizado.toMap(),
      where: 'id = ?',
      whereArgs: [atualizado.id],
    );

    return atualizado;
  }

  Future<void> excluir(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'veiculos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
