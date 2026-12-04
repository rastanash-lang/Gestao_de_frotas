import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../../data/database/database_helper.dart';
import '../utils/currency_helper.dart';
import '../utils/date_helper.dart';

enum TipoRelatorioFrota {
  financeiroGeral,
  ipva,
}

class ItemRelatorioTributo {
  final String tributoId;
  final String veiculoId;
  final String placa;
  final String modelo;
  final String tipoTributo;
  final int anoExercicio;
  final int totalParcelas;
  final int parcelasPagas;
  final double valorTotal;
  final double valorPago;
  final double valorPendente;
  final double valorVencido;
  final String statusGeral;
  final String? motoristaId;
  final String motoristaNome;
  final String tipoVinculoMotorista;

  const ItemRelatorioTributo({
    required this.tributoId,
    required this.veiculoId,
    required this.placa,
    required this.modelo,
    required this.tipoTributo,
    required this.anoExercicio,
    required this.totalParcelas,
    required this.parcelasPagas,
    required this.valorTotal,
    required this.valorPago,
    required this.valorPendente,
    required this.valorVencido,
    required this.statusGeral,
    this.motoristaId,
    this.motoristaNome = 'Sem motorista vinculado',
    this.tipoVinculoMotorista = 'Sem vínculo',
  });
}

class GrupoIpvaMotorista {
  final String? motoristaId;
  final String motoristaNome;
  final int quantidadeVeiculosOuIpvas;
  final double totalGeral;
  final double totalPago;
  final double totalAPagar;
  final double totalVencido;
  final List<ItemRelatorioTributo> itens;

  const GrupoIpvaMotorista({
    this.motoristaId,
    required this.motoristaNome,
    required this.quantidadeVeiculosOuIpvas,
    required this.totalGeral,
    required this.totalPago,
    required this.totalAPagar,
    required this.totalVencido,
    required this.itens,
  });
}

class RelatorioConsolidado {
  final TipoRelatorioFrota tipo;
  final String titulo;
  final int? anoFiltro;
  final double totalPago;
  final double totalAPagar;
  final double totalVencido;
  final double totalGeral;
  final List<ItemRelatorioTributo> itens;
  final List<GrupoIpvaMotorista> gruposPorMotorista;
  final String textoResumo;

  const RelatorioConsolidado({
    required this.tipo,
    required this.titulo,
    this.anoFiltro,
    required this.totalPago,
    required this.totalAPagar,
    required this.totalVencido,
    required this.totalGeral,
    required this.itens,
    this.gruposPorMotorista = const [],
    required this.textoResumo,
  });
}

class _InfoMotoristaVeiculo {
  final String? motoristaId;
  final String nome;
  final String origemVinculo;

  const _InfoMotoristaVeiculo({
    this.motoristaId,
    required this.nome,
    required this.origemVinculo,
  });
}

class RelatorioService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    final s = v.toString().trim().replaceAll(',', '.');
    return double.tryParse(s) ?? 0.0;
  }

  int _toInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString().trim()) ?? fallback;
  }

  Future> _mapearMotoristasPorVeiculo(
    DatabaseExecutor db,
  ) async {
    final rows = await db.rawQuery('''
      SELECT
        v.veiculo_id,
        v.motorista_id,
        v.ativo,
        v.data_inicio,
        m.nome AS nome_motorista
      FROM vinculos v
      LEFT JOIN motoristas m ON m.id = v.motorista_id
      ORDER BY v.ativo DESC, v.data_inicio DESC
    ''');

    final mapa = <String, _InfoMotoristaVeiculo>{};
    for (final row in rows) {
      final veiculoId = (row['veiculo_id'] ?? '').toString().trim();
      if (veiculoId.isEmpty) continue;

      final nomeRaw = (row['nome_motorista'] ?? '').toString().trim();
      if (nomeRaw.isEmpty) continue;

      final motoristaId = (row['motorista_id'] ?? '').toString().trim();
      final ativo = _toInt(row['ativo']) == 1;

      if (!mapa.containsKey(veiculoId)) {
        mapa[veiculoId] = _InfoMotoristaVeiculo(
          motoristaId: motoristaId.isEmpty ? null : motoristaId,
          nome: nomeRaw,
          origemVinculo: ativo ? 'Vínculo ativo' : 'Último vínculo',
        );
      } else if (ativo && mapa[veiculoId]!.origemVinculo != 'Vínculo ativo') {
        mapa[veiculoId] = _InfoMotoristaVeiculo(
          motoristaId: motoristaId.isEmpty ? null : motoristaId,
          nome: nomeRaw,
          origemVinculo: 'Vínculo ativo',
        );
      }
    }

    return mapa;
  }

  Future<RelatorioConsolidado> gerarRelatorio({
    required TipoRelatorioFrota tipo,
    int? anoExercicio,
  }) async {
    final db = await _dbHelper.database;
    final hojeIso = DateHelper.dateToIso(DateTime.now());

    final whereParts = <String>[];
    final whereArgs = <dynamic>[];

    if (tipo == TipoRelatorioFrota.ipva) {
      whereParts.add("UPPER(TRIM(t.tipo_tributo)) LIKE '%IPVA%'");
    }

    if (anoExercicio != null) {
      whereParts.add('t.ano_exercicio = ?');
      whereArgs.add(anoExercicio);
    }

    final whereSql =
        whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';

    final tributosRows = await db.rawQuery('''
      SELECT
        t.id,
        t.veiculo_id,
        t.tipo_tributo,
        t.ano_exercicio,
        t.total_parcelas,
        t.valor_total,
        t.status_geral,
        v.placa,
        v.modelo
      FROM tributos t
      LEFT JOIN veiculos v ON v.id = t.veiculo_id
      $whereSql
      ORDER BY t.ano_exercicio DESC, v.placa ASC, t.tipo_tributo ASC
    ''', whereArgs);

    final parcelasRows = await db.query('tributo_parcelas');
    final motoristasPorVeiculo = tipo == TipoRelatorioFrota.ipva
        ? await _mapearMotoristasPorVeiculo(db)
        : const <String, _InfoMotoristaVeiculo>{};

    final Map<String, List>> parcelasPorTributo = {};
    for (final p in parcelasRows) {
      final tId = (p['tributo_id'] ?? '').toString();
      if (tId.isEmpty) continue;
      parcelasPorTributo.putIfAbsent(tId, () => []).add(p);
    }

    double somaPago = 0.0;
    double somaAPagar = 0.0;
    double somaVencido = 0.0;
    double somaGeral = 0.0;

    final itens = <ItemRelatorioTributo>[];

    for (final row in tributosRows) {
      final tId = (row['id'] ?? '').toString();
      final vId = (row['veiculo_id'] ?? '').toString();
      final placa = (row['placa'] ?? 'Sem Placa').toString();
      final modelo = (row['modelo'] ?? '').toString();
      final tipoTrib = (row['tipo_tributo'] ?? 'Tributo').toString();
      final ano = _toInt(row['ano_exercicio'], fallback: DateTime.now().year);
      final totalParc = _toInt(row['total_parcelas'], fallback: 1);
      final valorTotal = _toDouble(row['valor_total']);
      final statusGeral = (row['status_geral'] ?? 'Em Aberto').toString();

      final parcelas = parcelasPorTributo[tId] ?? const [];

      double pagoItem = 0.0;
      double pendenteItem = 0.0;
      double vencidoItem = 0.0;
      int pagasCount = 0;

      if (parcelas.isNotEmpty) {
        for (final p in parcelas) {
          final valorParc = _toDouble(p['valor_parcela']);
          final statusParc = (p['status'] ?? '').toString().toLowerCase();
          final dataPag = (p['data_pagamento'] ?? '').toString().trim();
          final dataVenc = (p['data_vencimento'] ?? '').toString().trim();

          final estaPago = statusParc == 'pago' || dataPag.isNotEmpty;
          if (estaPago) {
            pagoItem += valorParc;
            pagasCount++;
          } else {
            final estaVencida = statusParc == 'vencido' ||
                (dataVenc.isNotEmpty && dataVenc.compareTo(hojeIso) < 0);
            if (estaVencida) {
              vencidoItem += valorParc;
            } else {
              pendenteItem += valorParc;
            }
          }
        }
      } else {
        final totalCalculado = valorTotal > 0 ? valorTotal : 0.0;
        if (statusGeral.toLowerCase() == 'pago' ||
            statusGeral.toLowerCase() == 'quitado') {
          pagoItem = totalCalculado;
          pagasCount = totalParc;
        } else {
          pendenteItem = totalCalculado;
        }
      }

      final valorEfetivo =
          valorTotal > 0 ? valorTotal : (pagoItem + pendenteItem + vencidoItem);

      somaPago += pagoItem;
      somaAPagar += pendenteItem;
      somaVencido += vencidoItem;
      somaGeral += valorEfetivo;

      final infoMot = motoristasPorVeiculo[vId];

      itens.add(
        ItemRelatorioTributo(
          tributoId: tId,
          veiculoId: vId,
          placa: placa,
          modelo: modelo,
          tipoTributo: tipoTrib,
          anoExercicio: ano,
          totalParcelas: parcelas.isNotEmpty ? parcelas.length : totalParc,
          parcelasPagas: pagasCount,
          valorTotal: valorEfetivo,
          valorPago: pagoItem,
          valorPendente: pendenteItem,
          valorVencido: vencidoItem,
          statusGeral: statusGeral,
          motoristaId: infoMot?.motoristaId,
          motoristaNome: infoMot?.nome ?? 'Sem motorista vinculado',
          tipoVinculoMotorista: infoMot?.origemVinculo ?? 'Sem vínculo',
        ),
      );
    }

    final gruposPorMotorista = tipo == TipoRelatorioFrota.ipva
        ? _agruparIpvaPorMotorista(itens)
        : const <GrupoIpvaMotorista>[];

    final tituloBase = tipo == TipoRelatorioFrota.ipva
        ? 'Relatório de IPVA'
        : 'Relatório Financeiro';
    final titulo =
        anoExercicio != null ? '$tituloBase ($anoExercicio)' : tituloBase;

    final buffer = StringBuffer()
      ..writeln(titulo)
      ..writeln('Registros: ${itens.length}')
      ..writeln('Total Geral: ${CurrencyHelper.formatar(somaGeral)}')
      ..writeln('Pago: ${CurrencyHelper.formatar(somaPago)}')
      ..writeln('A Pagar: ${CurrencyHelper.formatar(somaAPagar)}')
      ..writeln('Vencido: ${CurrencyHelper.formatar(somaVencido)}');

    if (gruposPorMotorista.isNotEmpty) {
      buffer.writeln('Motoristas no IPVA: ${gruposPorMotorista.length}');
      for (final g in gruposPorMotorista) {
        buffer.writeln(
          '- ${g.motoristaNome}: ${CurrencyHelper.formatar(g.totalGeral)} '
          '(Pago: ${CurrencyHelper.formatar(g.totalPago)} | '
          'A pagar: ${CurrencyHelper.formatar(g.totalAPagar)} | '
          'Vencido: ${CurrencyHelper.formatar(g.totalVencido)})',
        );
      }
    }

    return RelatorioConsolidado(
      tipo: tipo,
      titulo: titulo,
      anoFiltro: anoExercicio,
      totalPago: somaPago,
      totalAPagar: somaAPagar,
      totalVencido: somaVencido,
      totalGeral: somaGeral,
      itens: itens,
      gruposPorMotorista: gruposPorMotorista,
      textoResumo: buffer.toString().trim(),
    );
  }

  List<GrupoIpvaMotorista> _agruparIpvaPorMotorista(
    List<ItemRelatorioTributo> itens,
  ) {
    final Map<String, List<ItemRelatorioTributo>> porChave = {};

    for (final item in itens) {
      final chave = (item.motoristaId != null && item.motoristaId!.isNotEmpty)
          ? 'id:${item.motoristaId}'
          : 'nome:${item.motoristaNome}';
      porChave.putIfAbsent(chave, () => []).add(item);
    }

    final grupos = <GrupoIpvaMotorista>[];
    porChave.forEach((_, lista) {
      double gTotal = 0.0;
      double gPago = 0.0;
      double gAPagar = 0.0;
      double gVencido = 0.0;

      for (final item in lista) {
        gTotal += item.valorTotal;
        gPago += item.valorPago;
        gAPagar += item.valorPendente;
        gVencido += item.valorVencido;
      }

      final primeiro = lista.first;
      grupos.add(
        GrupoIpvaMotorista(
          motoristaId: primeiro.motoristaId,
          motoristaNome: primeiro.motoristaNome,
          quantidadeVeiculosOuIpvas: lista.length,
          totalGeral: gTotal,
          totalPago: gPago,
          totalAPagar: gAPagar,
          totalVencido: gVencido,
          itens: lista,
        ),
      );
    });

    grupos.sort((a, b) {
      if (a.motoristaNome == 'Sem motorista vinculado') return 1;
      if (b.motoristaNome == 'Sem motorista vinculado') return -1;
      return a.motoristaNome.toLowerCase().compareTo(b.motoristaNome.toLowerCase());
    });

    return grupos;
  }

  Future<void> exportarRelatorioCsv(RelatorioConsolidado relatorio) async {
    final linhas = <List<dynamic>>[
      [
        'tributo_id',
        'motorista_id',
        'motorista_nome',
        'origem_vinculo_motorista',
        'veiculo_id',
        'placa',
        'modelo',
        'tipo_tributo',
        'ano_exercicio',
        'parcelas_pagas',
        'total_parcelas',
        'valor_total',
        'valor_pago',
        'valor_a_pagar',
        'valor_vencido',
        'status_geral',
      ],
      for (final item in relatorio.itens)
        [
          item.tributoId,
          item.motoristaId ?? '',
          item.motoristaNome,
          item.tipoVinculoMotorista,
          item.veiculoId,
          item.placa,
          item.modelo,
          item.tipoTributo,
          item.anoExercicio,
          item.parcelasPagas,
          item.totalParcelas,
          item.valorTotal.toStringAsFixed(2),
          item.valorPago.toStringAsFixed(2),
          item.valorPendente.toStringAsFixed(2),
          item.valorVencido.toStringAsFixed(2),
          item.statusGeral,
        ],
    ];

    final csvConteudo = const ListToCsvConverter().convert(linhas);
    final prefixo = relatorio.tipo == TipoRelatorioFrota.ipva
        ? 'relatorio_ipva'
        : 'relatorio_financeiro';
    final nomeArquivo =
        '${prefixo}_${DateTime.now().millisecondsSinceEpoch}.csv';

    final dir = await getTemporaryDirectory();
    final arquivo = File('${dir.path}/$nomeArquivo');
    await arquivo.writeAsString('\uFEFF$csvConteudo', encoding: utf8);

    await Share.shareXFiles(
      [XFile(arquivo.path)],
      text: relatorio.titulo,
    );
  }
}
