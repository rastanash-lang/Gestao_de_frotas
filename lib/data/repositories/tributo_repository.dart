import 'package:uuid/uuid.dart';
import '../../core/utils/date_helper.dart';
import '../database/database_helper.dart';
import '../models/tributo_model.dart';

class ResumoFinanceiro {
  final double totalPago;
  final double totalAPagar;
  final double totalVencido;

  const ResumoFinanceiro({
    required this.totalPago,
    required this.totalAPagar,
    required this.totalVencido,
  });
}

class TributoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  /// Atualiza automaticamente parcelas vencidas que ainda constam como 'Pendente'
  /// e recalcula o status_geral de cada tributo ('Quitado' ou 'Em Aberto').
  Future<void> sincronizarStatusParcelas() async {
    final db = await _dbHelper.database;
    final hojeIso = DateHelper.dateToIso(DateTime.now());
    final now = DateHelper.nowIsoTimestamp();

    await db.update(
      'tributo_parcelas',
      {
        'status': 'Atrasado',
        'updated_at': now,
        'sync_status': 0,
      },
      where: "status = 'Pendente' AND data_vencimento < ?",
      whereArgs: [hojeIso],
    );

    final tributos = await db.query('tributos', columns: ['id']);
    for (final row in tributos) {
      final tributoId = row['id'] as String;
      await _recalcularStatusTributo(tributoId);
    }
  }

  Future<void> _recalcularStatusTributo(String tributoId) async {
    final db = await _dbHelper.database;
    final parcelas = await db.query(
      'tributo_parcelas',
      columns: ['status'],
      where: 'tributo_id = ?',
      whereArgs: [tributoId],
    );

    if (parcelas.isEmpty) return;

    final todasPagas = parcelas.every((p) => p['status'] == 'Pago');
    final novoStatus = todasPagas ? 'Quitado' : 'Em Aberto';

    await db.update(
      'tributos',
      {
        'status_geral': novoStatus,
        'updated_at': DateHelper.nowIsoTimestamp(),
        'sync_status': 0,
      },
      where: 'id = ?',
      whereArgs: [tributoId],
    );
  }

  /// Cria um tributo (IPVA ou Licenciamento) e gera suas parcelas automaticamente.
  /// Se [valoresParcelas] for informado, respeita os valores exatos de cada parcela;
  /// caso contrário, divide o [valorTotal] igualmente entre [totalParcelas].
  Future<TributoModel> criarTributoComParcelas({
    required String veiculoId,
    required String tipoTributo,
    required int anoExercicio,
    required int totalParcelas,
    required double valorTotal,
    required List<DateTime> datasVencimento,
    List<double>? valoresParcelas,
    List<bool>? parcelasJaPagas,
  }) async {
    if (totalParcelas < 1 || datasVencimento.length != totalParcelas) {
      throw Exception('Quantidade de vencimentos inválida para o total de parcelas.');
    }

    final db = await _dbHelper.database;
    final now = DateHelper.nowIsoTimestamp();
    final hojeIso = DateHelper.dateToIso(DateTime.now());
    final tributoId = _uuid.v4();

    final calculados = <double>[];
    if (valoresParcelas != null && valoresParcelas.length == totalParcelas) {
      for (final v in valoresParcelas) {
        calculados.add(double.parse(v.toStringAsFixed(2)));
      }
    } else {
      final baseParcela = double.parse((valorTotal / totalParcelas).toStringAsFixed(2));
      double somaAnterior = 0;
      for (int i = 0; i < totalParcelas; i++) {
        if (i == totalParcelas - 1) {
          calculados.add(double.parse((valorTotal - somaAnterior).toStringAsFixed(2)));
        } else {
          calculados.add(baseParcela);
          somaAnterior += baseParcela;
        }
      }
    }

    final parcelasModels = <TributoParcelaModel>[];
    for (int i = 0; i < totalParcelas; i++) {
      final vencIso = DateHelper.dateToIso(datasVencimento[i]);
      final jaPago = parcelasJaPagas != null && i < parcelasJaPagas.length
          ? parcelasJaPagas[i]
          : false;

      String statusParcela;
      String? dataPag;
      if (jaPago) {
        statusParcela = 'Pago';
        dataPag = hojeIso;
      } else if (vencIso.compareTo(hojeIso) < 0) {
        statusParcela = 'Atrasado';
      } else {
        statusParcela = 'Pendente';
      }

      parcelasModels.add(
        TributoParcelaModel(
          id: _uuid.v4(),
          tributoId: tributoId,
          numeroParcela: i + 1,
          valorParcela: calculados[i],
          dataVencimento: vencIso,
          dataPagamento: dataPag,
          status: statusParcela,
          createdAt: now,
          updatedAt: now,
          syncStatus: 0,
        ),
      );
    }

    final todasPagas = parcelasModels.every((p) => p.isPago);
    final tributo = TributoModel(
      id: tributoId,
      veiculoId: veiculoId,
      tipoTributo: tipoTributo,
      anoExercicio: anoExercicio,
      totalParcelas: totalParcelas,
      valorTotal: double.parse(valorTotal.toStringAsFixed(2)),
      statusGeral: todasPagas ? 'Quitado' : 'Em Aberto',
      createdAt: now,
      updatedAt: now,
      syncStatus: 0,
      parcelas: parcelasModels,
    );

    await db.transaction((txn) async {
      await txn.insert('tributos', tributo.toMap());
      for (final p in parcelasModels) {
        await txn.insert('tributo_parcelas', p.toMap());
      }
    });

    return tributo;
  }

  /// Lista parcelas enriquecidas com placa, modelo, tipo de tributo e ano
  Future<List<TributoParcelaModel>> listarParcelas({
    String? filtroStatus, // 'Todos', 'Pendente', 'Atrasado', 'Pago'
    String? tipoTributo, // 'Todos', 'IPVA', 'Licenciamento'
    String? buscaPlacaOuModelo,
  }) async {
    await sincronizarStatusParcelas();
    final db = await _dbHelper.database;

    final whereClauses = <String>[];
    final args = <dynamic>[];

    if (filtroStatus != null && filtroStatus != 'Todos') {
      whereClauses.add('tp.status = ?');
      args.add(filtroStatus);
    }

    if (tipoTributo != null && tipoTributo != 'Todos') {
      whereClauses.add('t.tipo_tributo = ?');
      args.add(tipoTributo);
    }

    if (buscaPlacaOuModelo != null && buscaPlacaOuModelo.trim().isNotEmpty) {
      final termo = '%${buscaPlacaOuModelo.trim().toUpperCase()}%';
      whereClauses.add('(UPPER(v.placa) LIKE ? OR UPPER(v.modelo) LIKE ?)');
      args.addAll([termo, termo]);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT
        tp.*,
        t.tipo_tributo,
        t.ano_exercicio,
        v.placa AS placa_veiculo,
        v.modelo AS modelo_veiculo
      FROM tributo_parcelas tp
      INNER JOIN tributos t ON t.id = tp.tributo_id
      INNER JOIN veiculos v ON v.id = t.veiculo_id
      $whereSql
      ORDER BY
        CASE WHEN tp.status = 'Pago' THEN 1 ELSE 0 END ASC,
        tp.data_vencimento ASC,
        tp.numero_parcela ASC
    ''', args);

    return rows.map(TributoParcelaModel.fromMap).toList();
  }

  /// Alterna entre Pago e Pendente/Atrasado em 1 toque e atualiza o tributo pai
  Future<void> alternarPagamentoParcela(TributoParcelaModel parcela) async {
    final db = await _dbHelper.database;
    final now = DateHelper.nowIsoTimestamp();
    final hojeIso = DateHelper.dateToIso(DateTime.now());

    final vaiPagar = !parcela.isPago;
    String novoStatus;
    String? novaDataPagamento;

    if (vaiPagar) {
      novoStatus = 'Pago';
      novaDataPagamento = hojeIso;
    } else {
      novaDataPagamento = null;
      novoStatus =
          parcela.dataVencimento.compareTo(hojeIso) < 0 ? 'Atrasado' : 'Pendente';
    }

    await db.update(
      'tributo_parcelas',
      {
        'status': novoStatus,
        'data_pagamento': novaDataPagamento,
        'updated_at': now,
        'sync_status': 0,
      },
      where: 'id = ?',
      whereArgs: [parcela.id],
    );

    await _recalcularStatusTributo(parcela.tributoId);
  }

  Future<void> excluirTributo(String tributoId) async {
    final db = await _dbHelper.database;
    await db.delete('tributos', where: 'id = ?', whereArgs: [tributoId]);
  }

  Future<ResumoFinanceiro> obterResumo() async {
    await sincronizarStatusParcelas();
    final db = await _dbHelper.database;

    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN status = 'Pago' THEN valor_parcela ELSE 0 END), 0) AS total_pago,
        COALESCE(SUM(CASE WHEN status != 'Pago' THEN valor_parcela ELSE 0 END), 0) AS total_a_pagar,
        COALESCE(SUM(CASE WHEN status = 'Atrasado' THEN valor_parcela ELSE 0 END), 0) AS total_vencido
      FROM tributo_parcelas
    ''');

    final r = rows.first;
    return ResumoFinanceiro(
      totalPago: (r['total_pago'] as num?)?.toDouble() ?? 0.0,
      totalAPagar: (r['total_a_pagar'] as num?)?.toDouble() ?? 0.0,
      totalVencido: (r['total_vencido'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
