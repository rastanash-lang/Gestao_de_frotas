import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/validators.dart';
import '../database/database_helper.dart';
import '../models/motorista_model.dart';

class MotoristaRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  String _apenasDigitos(String valor) {
    return valor.replaceAll(RegExp(r'[^0-9]'), '');
  }

  Future<List<MotoristaModel>> listarTodos({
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
      final texto = '%${busca.trim()}%';
      final digitosBusca = _apenasDigitos(busca);
      final cpfLimpo = Validators.limparCpf(busca);

      final condicoesBusca = <String>['nome LIKE ?', 'cpf LIKE ?'];
      args.addAll([texto, '%$cpfLimpo%']);

      if (digitosBusca.isNotEmpty) {
        condicoesBusca.add('cpf LIKE ?');
        args.add('%$digitosBusca%');
      }

      whereClauses.add('(${condicoesBusca.join(' OR ')})');
    }

    final rows = await db.query(
      'motoristas',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'nome ASC',
    );

    return rows.map(MotoristaModel.fromMap).toList();
  }

  Future<MotoristaModel?> buscarPorId(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'motoristas',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MotoristaModel.fromMap(rows.first);
  }

  Future<MotoristaModel?> buscarPorCpf(String cpf) async {
    final db = await _dbHelper.database;
    final cpfLimpo = Validators.limparCpf(cpf);
    if (cpfLimpo.isEmpty) return null;

    final cpfSemZero = cpfLimpo.replaceFirst(RegExp(r'^0+'), '');

    final rows = await db.query(
      'motoristas',
      where: cpfSemZero.isNotEmpty && cpfSemZero != cpfLimpo
          ? 'cpf = ? OR cpf = ?'
          : 'cpf = ?',
      whereArgs: cpfSemZero.isNotEmpty && cpfSemZero != cpfLimpo
          ? [cpfLimpo, cpfSemZero]
          : [cpfLimpo],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return MotoristaModel.fromMap(rows.first);
  }

  Future<MotoristaModel> salvar(
    MotoristaModel motorista, {
    bool ignorarDuplicadoPorId = false,
  }) async {
    final db = await _dbHelper.database;
    final now = DateHelper.nowIsoTimestamp();
    final cpfLimpo = Validators.limparCpf(motorista.cpf);

    final existenteCpf = await buscarPorCpf(cpfLimpo);
    if (existenteCpf != null && existenteCpf.id != motorista.id) {
      throw Exception('Já existe um motorista cadastrado com este CPF.');
    }

    if (motorista.id.isNotEmpty) {
      final existenteId = await buscarPorId(motorista.id);
      if (existenteId != null && ignorarDuplicadoPorId) {
        return existenteId;
      }
    }

    final ehNovo = motorista.id.isEmpty;
    final registro = motorista.copyWith(
      id: ehNovo ? _uuid.v4() : motorista.id,
      cpf: cpfLimpo,
      createdAt: ehNovo ? now : motorista.createdAt,
      updatedAt: now,
      syncStatus: 0,
    );

    await db.insert(
      'motoristas',
      registro.toMap(),
      conflictAlgorithm:
          ignorarDuplicadoPorId ? ConflictAlgorithm.ignore : ConflictAlgorithm.abort,
    );

    return registro;
  }

  Future<MotoristaModel> atualizar(MotoristaModel motorista) async {
    final db = await _dbHelper.database;
    final cpfLimpo = Validators.limparCpf(motorista.cpf);

    final existente = await buscarPorCpf(cpfLimpo);
    if (existente != null && existente.id != motorista.id) {
      throw Exception('Já existe outro motorista com este CPF.');
    }

    final atualizado = motorista.copyWith(
      cpf: cpfLimpo,
      updatedAt: DateHelper.nowIsoTimestamp(),
      syncStatus: 0,
    );

    await db.update(
      'motoristas',
      atualizado.toMap(),
      where: 'id = ?',
      whereArgs: [atualizado.id],
    );

    return atualizado;
  }

  Future<void> excluir(String id) async {
    final db = await _dbHelper.database;
    final vinculosAtivos = await db.query(
      'vinculos',
      where: 'motorista_id = ? AND ativo = 1',
      whereArgs: [id],
      limit: 1,
    );
    if (vinculosAtivos.isNotEmpty) {
      throw Exception(
        'Não é possível excluir motorista com vínculo ativo em veículo. Encerre o vínculo antes.',
      );
    }

    await db.delete(
      'motoristas',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
