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

  _mapearMotoristasPorVeiculo(DatabaseExecutor db) async {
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

    final mapa = {};
    for (final row in rows) {
      final veiculoId = (row['veiculo_id'] ?? '').toString().trim();
      if (veiculoId.isEmpty) continue;

      final nomeRaw = (row['nome_motorista'] ?? '').toString().trim();
      if (nomeRaw.isEmpty) continue;

      final motoristaId = (row['motorista_id'] ?? '').toString().trim();
      final ativo = _toInt(row['ativo']) == 1;

      final atual = mapa[veiculoId];
      if (atual == null) {
        mapa[veiculoId] = _InfoMotoristaVeiculo(
          motoristaId: motoristaId.isEmpty ? null : motoristaId,
          nome: nomeRaw,
          origemVinculo: ativo ? 'Vínculo ativo' : 'Último vínculo',
        );
      } else if (ativo && atual.origemVinculo != 'Vínculo ativo') {
        mapa[veiculoId] = _InfoMotoristaVeiculo(
          motoristaId: motoristaId.isEmpty ? null : motoristaId,
          nome: nomeRaw,
          origemVinculo: 'Vínculo ativo',
        );
      }
    }

    return mapa;
  }

  gerarRelatorio({
    required TipoRelatorioFrota tipo,
    int? anoExercicio,
  }) async {
    final db = await _dbHelper.database;
    final hojeIso = DateHelper.dateToIso(DateTime.now());

    final whereParts = [];
    final whereArgs = [];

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
        : {};

    final parcelasPorTributo = {};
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
    final porChave = {};

    for (final item in itens) {
      final chave = (item.motoristaId != null && item.motoristaId!.isNotEmpty)
          ? 'id:${item.motoristaId}'
          : 'nome:${item.motoristaNome}';
      porChave.putIfAbsent(chave, () => <ItemRelatorioTributo>[]).add(item);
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
      return a.motoristaNome
          .toLowerCase()
          .compareTo(b.motoristaNome.toLowerCase());
    });

    return grupos;
  }

  String _sanitizarPdf(String input) {
    final semAcento = input
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c')
        .replaceAll('Á', 'A')
        .replaceAll('À', 'A')
        .replaceAll('Ã', 'A')
        .replaceAll('Â', 'A')
        .replaceAll('É', 'E')
        .replaceAll('Ê', 'E')
        .replaceAll('Í', 'I')
        .replaceAll('Ó', 'O')
        .replaceAll('Ô', 'O')
        .replaceAll('Õ', 'O')
        .replaceAll('Ú', 'U')
        .replaceAll('Ç', 'C')
        .replaceAll('•', '-')
        .replaceAll('–', '-');
    return semAcento
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ');
  }

  List<int> _construirBytesPdfSimples(List<String> linhas) {
    final streamBuf = StringBuffer();
    streamBuf.writeln('BT');
    streamBuf.writeln('/F1 10 Tf');
    streamBuf.writeln('40 760 Td');
    streamBuf.writeln('14 TL');

    final limitadas = linhas.take(48).toList();
    for (int i = 0; i < limitadas.length; i++) {
      final safe = _sanitizarPdf(limitadas[i]);
      if (i == 0) {
        streamBuf.writeln('($safe) Tj');
      } else {
        streamBuf.writeln('T* ($safe) Tj');
      }
    }
    streamBuf.writeln('ET');
    final streamStr = streamBuf.toString();

    final obj1 = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n';
    final obj2 = '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n';
    final obj3 =
        '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>\nendobj\n';
    final obj4 =
        '4 0 obj\n<< /Length ${streamStr.length} >>\nstream\n$streamStr\nendstream\nendobj\n';
    final obj5 =
        '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n';

    final header = '%PDF-1.4\n';
    final offsets = <int>[0];
    final body = StringBuffer(header);

    for (final obj in [obj1, obj2, obj3, obj4, obj5]) {
      offsets.add(body.length);
      body.write(obj);
    }

    final xrefStart = body.length;
    body.write('xref\n0 6\n');
    body.write('0000000000 65535 f \n');
    for (int i = 1; i < offsets.length; i++) {
      final offStr = offsets[i].toString().padLeft(10, '0');
      body.write('$offStr 00000 n \n');
    }
    body.write(
      'trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n$xrefStart\n%%EOF\n',
    );

    return latin1.encode(body.toString());
  }

  Future<File> gerarArquivoPdf(RelatorioConsolidado relatorio) async {
    final linhas = <String>[
      relatorio.titulo,
      'Total Geral: ${CurrencyHelper.formatar(relatorio.totalGeral)}',
      'Pago: ${CurrencyHelper.formatar(relatorio.totalPago)} | A Pagar: ${CurrencyHelper.formatar(relatorio.totalAPagar)} | Vencido: ${CurrencyHelper.formatar(relatorio.totalVencido)}',
      '------------------------------------------------------------',
    ];

    if (relatorio.tipo == TipoRelatorioFrota.ipva &&
        relatorio.gruposPorMotorista.isNotEmpty) {
      linhas.add('SEPARACAO POR MOTORISTA (IPVA):');
      for (final g in relatorio.gruposPorMotorista) {
        linhas.add(
          'Motorista: ${g.motoristaNome} (${g.quantidadeVeiculosOuIpvas}) - Total: ${CurrencyHelper.formatar(g.totalGeral)}',
        );
        linhas.add(
          '  Pago: ${CurrencyHelper.formatar(g.totalPago)} | A Pagar: ${CurrencyHelper.formatar(g.totalAPagar)} | Vencido: ${CurrencyHelper.formatar(g.totalVencido)}',
        );
        for (final it in g.itens) {
          linhas.add(
            '  - ${it.placa} (${it.anoExercicio}): Total ${CurrencyHelper.formatar(it.valorTotal)} | Pago ${CurrencyHelper.formatar(it.valorPago)}',
          );
        }
      }
    } else {
      for (final it in relatorio.itens) {
        linhas.add(
          '${it.placa} | ${it.tipoTributo} (${it.anoExercicio}) | Total: ${CurrencyHelper.formatar(it.valorTotal)} | Pago: ${CurrencyHelper.formatar(it.valorPago)}',
        );
      }
    }

    final bytes = _construirBytesPdfSimples(linhas);
    final prefixo = relatorio.tipo == TipoRelatorioFrota.ipva
        ? 'relatorio_ipva'
        : 'relatorio_financeiro';
    final dir = await getTemporaryDirectory();
    final arquivo = File(
      '${dir.path}/${prefixo}_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await arquivo.writeAsBytes(bytes, flush: true);
    return arquivo;
  }

  Future<void> exportarRelatorioPdf(RelatorioConsolidado relatorio) async {
    final arquivo = await gerarArquivoPdf(relatorio);
    await Share.shareXFiles(
      [XFile(arquivo.path, mimeType: 'application/pdf')],
      text: relatorio.titulo,
      subject: relatorio.titulo,
    );
  }

  Future<void> enviarRelatorioPorCanal(
    RelatorioConsolidado relatorio, {
    required String canal, // 'WhatsApp' ou 'E-mail'
    bool incluirPdf = true,
  }) async {
    final cabecalhoCanal = 'Envio via $canal:\n${relatorio.textoResumo}';
    if (incluirPdf) {
      final arquivoPdf = await gerarArquivoPdf(relatorio);
      await Share.shareXFiles(
        [XFile(arquivoPdf.path, mimeType: 'application/pdf')],
        text: cabecalhoCanal,
        subject: relatorio.titulo,
      );
    } else {
      await Share.share(
        cabecalhoCanal,
        subject: relatorio.titulo,
      );
    }
  }

  exportarRelatorioCsv(RelatorioConsolidado relatorio) async {
    final linhas = [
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
