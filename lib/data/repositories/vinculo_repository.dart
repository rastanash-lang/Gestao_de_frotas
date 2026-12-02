import 'package:uuid/uuid.dart';
import '../../core/utils/date_helper.dart';
import '../database/database_helper.dart';
import '../models/motorista_model.dart';
import '../models/veiculo_model.dart';
import '../models/vinculo_model.dart';

class VinculoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  /// Lista vínculos ativos de um veículo
  Future<List<VinculoModel>> listarAtivosDoVeiculo(String veiculoId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT v.*, m.nome AS nome_motorista
      FROM vinculos v
      INNER JOIN motoristas m ON m.id = v.motorista_id
      WHERE v.veiculo_id = ? AND v.ativo = 1
      ORDER BY v.data_inicio DESC
    ''', [veiculoId]);

    return rows.map(VinculoModel.fromMap).toList();
  }

  /// Lista histórico completo de vínculos de um veículo
  Future<List<VinculoModel>> listarHistoricoDoVeiculo(String veiculoId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT v.*, m.nome AS nome_motorista
      FROM vinculos v
      INNER JOIN motoristas m ON m.id = v.motorista_id
      WHERE v.veiculo_id = ?
      ORDER BY v.ativo DESC, v.data_inicio DESC
    ''', [veiculoId]);

    return rows.map(VinculoModel.fromMap).toList();
  }

  /// Lista histórico de veículos de um motorista
  Future<List<VinculoModel>> listarHistoricoDoMotorista(String motoristaId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT v.*, ve.placa AS placa_veiculo, ve.modelo AS modelo_veiculo
      FROM vinculos v
      INNER JOIN veiculos ve ON ve.id = v.veiculo_id
      WHERE v.motorista_id = ?
      ORDER BY v.ativo DESC, v.data_inicio DESC
    ''', [motoristaId]);

    return rows.map(VinculoModel.fromMap).toList();
  }

  /// Valida regras de bloqueio antes de criar o vínculo:
  /// 1) Motorista deve estar Ativo e com CNH válida
  /// 2) Se categoria C, D ou E, exame toxicológico não pode estar vencido
  /// 3) Motorista não pode já estar vinculado ativamente a outro veículo
  Future<void> validarNovoVinculo({
    required VeiculoModel veiculo,
    required MotoristaModel motorista,
  }) async {
    if (veiculo.status != 'Ativo') {
      throw Exception(
        'O veículo ${veiculo.placa} está "${veiculo.status}". Apenas veículos Ativos podem receber vínculo.',
      );
    }

    if (motorista.status != 'Ativo') {
      throw Exception(
        'O motorista ${motorista.nome} está Inativo e não pode ser vinculado.',
      );
    }

    if (DateHelper.estaVencido(motorista.validadeCnh)) {
      throw Exception(
        'Vínculo bloqueado: a CNH de ${motorista.nome} venceu em ${DateHelper.isoParaBr(motorista.validadeCnh)}.',
      );
    }

    if (motorista.exigeToxicologico &&
        DateHelper.estaVencido(motorista.validadeToxicologico)) {
      throw Exception(
        'Vínculo bloqueado: o exame toxicológico de ${motorista.nome} está vencido (${DateHelper.isoParaBr(motorista.validadeToxicologico)}).',
      );
    }

    final db = await _dbHelper.database;
    final outrosAtivos = await db.rawQuery('''
      SELECT v.id, ve.placa
      FROM vinculos v
      INNER JOIN veiculos ve ON ve.id = v.veiculo_id
      WHERE v.motorista_id = ? AND v.ativo = 1 AND v.veiculo_id != ?
      LIMIT 1
    ''', [motorista.id, veiculo.id]);

    if (outrosAtivos.isNotEmpty) {
      final placaAtual = outrosAtivos.first['placa'] ?? 'outro veículo';
      throw Exception(
        'Vínculo bloqueado: ${motorista.nome} já está vinculado ativamente ao veículo $placaAtual.',
      );
    }
  }

  Future<VinculoModel> criarVinculo({
    required VeiculoModel veiculo,
    required MotoristaModel motorista,
    String? dataInicioIso,
  }) async {
    await validarNovoVinculo(veiculo: veiculo, motorista: motorista);

    final db = await _dbHelper.database;
    final now = DateHelper.nowIsoTimestamp();
    final inicio = dataInicioIso ?? DateHelper.dateToIso(DateTime.now());

    // Evita duplicar exatamente o mesmo vínculo ativo no mesmo veículo
    final mesmoVinculo = await db.query(
      'vinculos',
      where: 'veiculo_id = ? AND motorista_id = ? AND ativo = 1',
      whereArgs: [veiculo.id, motorista.id],
      limit: 1,
    );
    if (mesmoVinculo.isNotEmpty) {
      throw Exception('${motorista.nome} já está vinculado ativamente a este veículo.');
    }

    final vinculo = VinculoModel(
      id: _uuid.v4(),
      veiculoId: veiculo.id,
      motoristaId: motorista.id,
      dataInicio: inicio,
      dataFim: null,
      ativo: 1,
      createdAt: now,
      updatedAt: now,
      syncStatus: 0,
      nomeMotorista: motorista.nome,
    );

    await db.insert('vinculos', vinculo.toMap());
    return vinculo;
  }

  Future<void> encerrarVinculo(String vinculoId) async {
    final db = await _dbHelper.database;
    final hojeIso = DateHelper.dateToIso(DateTime.now());
    final now = DateHelper.nowIsoTimestamp();

    await db.update(
      'vinculos',
      {
        'ativo': 0,
        'data_fim': hojeIso,
        'updated_at': now,
        'sync_status': 0,
      },
      where: 'id = ?',
      whereArgs: [vinculoId],
    );
  }
}
