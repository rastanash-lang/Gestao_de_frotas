import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/database_helper.dart';
import '../utils/date_helper.dart';
import '../utils/validators.dart';

enum ImportDuplicatePolicy {
  ignoreDuplicates,
  updateExisting,
}

class ResultadoImportacaoCsv {
  final String tipoDetectado;
  final int importados;
  final int ignoradosDuplicados;
  final int atualizadosDuplicados;
  final int erros;
  final List<String> mensagens;

  const ResultadoImportacaoCsv({
    this.tipoDetectado = 'Desconhecido',
    required this.importados,
    required this.ignoradosDuplicados,
    this.atualizadosDuplicados = 0,
    required this.erros,
    required this.mensagens,
  });
}

class CsvBackupService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  String _limparCelula(dynamic valor) {
    if (valor == null) return '';
    final s = valor.toString().replaceAll('\uFEFF', '').trim();
    if (s.isEmpty) return '';
    final lower = s.toLowerCase();
    if (lower == 'null' || lower == 'nan' || lower == 'none') return '';
    return s;
  }

  String _apenasDigitos(String valor) {
    return valor.replaceAll(RegExp(r'[^0-9]'), '');
  }

  String _normalizarCpfComZeroEsquerda(String valor) {
    final digitos = _apenasDigitos(valor);
    if (digitos.isEmpty) return '';
    if (digitos.length < 11) {
      return digitos.padLeft(11, '0');
    }
    return digitos;
  }

  String _normalizarCnhComZeroEsquerda(String valor) {
    final digitos = _apenasDigitos(valor);
    if (digitos.isEmpty) return '';
    if (digitos.length < 11) {
      return digitos.padLeft(11, '0');
    }
    return digitos;
  }

  String _normalizarRenavam(String valor) {
    return _apenasDigitos(valor);
  }

  Future<String?> _resolverMotoristaId(
    DatabaseExecutor db,
    String referenciaMotorista,
  ) async {
    final limpo = _limparCelula(referenciaMotorista);
    if (limpo.isEmpty) return null;

    final porId = await db.query(
      'motoristas',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [limpo],
      limit: 1,
    );
    if (porId.isNotEmpty) {
      return porId.first['id'].toString();
    }

    final cpfNormalizado = _normalizarCpfComZeroEsquerda(limpo);
    final cpfSemZero = cpfNormalizado.replaceFirst(RegExp(r'^0+'), '');

    final motoristas = await db.query('motoristas', columns: ['id', 'cpf']);
    for (final m in motoristas) {
      final cpfBancoDigitos = _apenasDigitos((m['cpf'] ?? '').toString());
      final cpfBancoNormalizado = cpfBancoDigitos.length < 11
          ? cpfBancoDigitos.padLeft(11, '0')
          : cpfBancoDigitos;

      if (cpfBancoNormalizado == cpfNormalizado ||
          (cpfSemZero.isNotEmpty && cpfBancoDigitos == cpfSemZero)) {
        return m['id'].toString();
      }
    }

    return null;
  }

  int? _toInt(dynamic valor) {
    final s = _limparCelula(valor);
    if (s.isEmpty) return null;
    final asInt = int.tryParse(s);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(s.replaceAll(',', '.'));
    return asDouble?.round();
  }

  double? _toDouble(dynamic valor) {
    final s = _limparCelula(valor)
        .replaceAll('R\$', '')
        .replaceAll('r\$', '')
        .trim();
    if (s.isEmpty) return null;
    if (s.contains(',') && s.contains('.')) {
      // Formato brasileiro: 80.267,00 -> 80267.00
      return double.tryParse(s.replaceAll('.', '').replaceAll(',', '.'));
    }
    if (s.contains(',') && !s.contains('.')) {
      return double.tryParse(s.replaceAll(',', '.'));
    }
    return double.tryParse(s);
  }

  String _valorPorColuna(
    List<dynamic> row,
    Map<String, int> indiceColunas,
    List<String> nomesPossiveis,
    int indiceFallback,
  ) {
    for (final nome in nomesPossiveis) {
      final idx = indiceColunas[nome.toLowerCase()];
      if (idx != null && idx >= 0 && idx < row.length) {
        return _limparCelula(row[idx]);
      }
    }
    if (indiceColunas.isEmpty &&
        indiceFallback >= 0 &&
        indiceFallback < row.length) {
      return _limparCelula(row[indiceFallback]);
    }
    return '';
  }

  Future<String?> _selecionarArquivo({
    required List<String> extensoesPermitidas,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    final nomeLower = file.name.toLowerCase();
    final extValida =
        extensoesPermitidas.any((ext) => nomeLower.endsWith('.$ext'));
    if (!extValida) {
      throw Exception(
        'Arquivo inválido (${file.name}). Selecione um arquivo ${extensoesPermitidas.map((e) => '.$e').join(' ou ')}.',
      );
    }

    String conteudo = '';
    if (file.path != null && file.path!.isNotEmpty) {
      conteudo = await File(file.path!).readAsString(encoding: utf8);
    } else if (file.bytes != null && file.bytes!.isNotEmpty) {
      conteudo = utf8.decode(file.bytes!, allowMalformed: true);
    } else {
      throw Exception('Não foi possível ler o arquivo "${file.name}".');
    }

    conteudo = conteudo.replaceAll('\uFEFF', '').replaceAll('\r\n', '\n');
    if (conteudo.trim().isEmpty) {
      throw Exception('O arquivo selecionado está vazio.');
    }

    return conteudo;
  }

  /// Botão inteligente: detecta automaticamente se o arquivo é CSV de Vínculos,
  /// Tributos, Parcelas, Veículos ou Motoristas, ou JSON unificado/backup.
  Future<ResultadoImportacaoCsv> importarArquivoInteligente({
    ImportDuplicatePolicy politicaDuplicados =
        ImportDuplicatePolicy.ignoreDuplicates,
  }) async {
    final conteudo =
        await _selecionarArquivo(extensoesPermitidas: ['csv', 'json', 'txt']);
    if (conteudo == null) {
      return const ResultadoImportacaoCsv(
        tipoDetectado: 'Cancelado',
        importados: 0,
        ignoradosDuplicados: 0,
        atualizadosDuplicados: 0,
        erros: 0,
        mensagens: ['Seleção de arquivo cancelada.'],
      );
    }

    final trimmed = conteudo.trimLeft();
    if (trimmed.startsWith('{')) {
      return _importarConteudoJson(
        trimmed,
        rotulo: 'JSON Inteligente',
        politicaDuplicados: politicaDuplicados,
      );
    }

    return _importarConteudoCsv(
      conteudo,
      politicaDuplicados: politicaDuplicados,
    );
  }

  Future<ResultadoImportacaoCsv> _importarConteudoCsv(
    String conteudo, {
    required ImportDuplicatePolicy politicaDuplicados,
  }) async {
    final primeiraLinha = conteudo.split('\n').first;
    final separador =
        primeiraLinha.contains(';') && !primeiraLinha.contains(',') ? ';' : ',';

    final linhas = const CsvToListConverter(eol: '\n').convert(
      conteudo,
      fieldDelimiter: separador,
    );

    if (linhas.isEmpty) {
      throw Exception('O arquivo CSV não contém linhas válidas.');
    }

    // Se a primeira linha for metadado de planilha ("Colunas1,Colunas2...") e a segunda for o cabeçalho real, pula a linha 0
    int linhaCabecalhoIdx = 0;
    final linha0 =
        linhas.first.map((e) => _limparCelula(e).toLowerCase()).toList();
    if (linhas.length > 1 &&
        linha0.any((c) => c.startsWith('colunas'))) {
      linhaCabecalhoIdx = 1;
    }

    final primeira = linhas[linhaCabecalhoIdx]
        .map((e) => _limparCelula(e).toLowerCase())
        .toList();
    final Map<String, int> mapaColunas = {};
    for (int c = 0; c < primeira.length; c++) {
      if (primeira[c].isNotEmpty) {
        mapaColunas[primeira[c]] = c;
      }
    }

    String tipoDetectado = 'CSV';
    if (mapaColunas.containsKey('tributo_id') ||
        mapaColunas.containsKey('numero_parcela')) {
      tipoDetectado = 'Parcelas de Tributo (tributo_parcelas)';
    } else if (mapaColunas.containsKey('tipo_tributo') ||
        mapaColunas.containsKey('ano_exercicio')) {
      tipoDetectado = 'Tributos (tributos)';
    } else if (mapaColunas.containsKey('motorista_id') ||
        mapaColunas.containsKey('motorista_cpf') ||
        mapaColunas.containsKey('data_inicio')) {
      tipoDetectado = 'Vínculos (vinculos)';
    } else if (mapaColunas.containsKey('placa') ||
        mapaColunas.containsKey('modelo') ||
        mapaColunas.containsKey('veiculos')) {
      tipoDetectado = 'Veículos (veiculos)';
    } else if (mapaColunas.containsKey('cpf') ||
        mapaColunas.containsKey('nome')) {
      tipoDetectado = 'Motoristas (motoristas)';
    } else {
      throw Exception(
        'Não foi possível identificar a tabela do CSV pelas colunas: ${primeira.join(", ")}',
      );
    }

    final temCabecalho = mapaColunas.isNotEmpty;
    final inicioIdx = temCabecalho ? linhaCabecalhoIdx + 1 : 0;

    int importados = 0;
    int duplicadosIgnorados = 0;
    int duplicadosAtualizados = 0;
    int erros = 0;
    final mensagens = <String>[];

    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = ON');

      for (int i = inicioIdx; i < linhas.length; i++) {
        final row = linhas[i];
        if (row.isEmpty || row.every((c) => _limparCelula(c).isEmpty)) {
          continue;
        }

        try {
          _StatusLinha resLinha;
          if (tipoDetectado.startsWith('Vínculos')) {
            resLinha = await _inserirVinculo(
              txn,
              row,
              mapaColunas,
              i + 1,
              politicaDuplicados,
            );
          } else if (tipoDetectado.startsWith('Tributos')) {
            resLinha = await _inserirTributo(
              txn,
              row,
              mapaColunas,
              i + 1,
              politicaDuplicados,
            );
          } else if (tipoDetectado.startsWith('Parcelas')) {
            resLinha = await _inserirParcela(
              txn,
              row,
              mapaColunas,
              i + 1,
              politicaDuplicados,
            );
          } else if (tipoDetectado.startsWith('Veículos')) {
            resLinha = await _inserirVeiculo(
              txn,
              row,
              mapaColunas,
              i + 1,
              politicaDuplicados,
            );
          } else if (tipoDetectado.startsWith('Motoristas')) {
            resLinha = await _inserirMotorista(
              txn,
              row,
              mapaColunas,
              i + 1,
              politicaDuplicados,
            );
          } else {
            continue;
          }

          if (resLinha == _StatusLinha.inserido) {
            importados++;
          } else if (resLinha == _StatusLinha.atualizado) {
            duplicadosAtualizados++;
          } else if (resLinha == _StatusLinha.duplicado) {
            duplicadosIgnorados++;
          }
        } catch (e) {
          erros++;
          if (mensagens.length < 25) {
            mensagens.add(
              'Linha ${i + 1}: ${e.toString().replaceFirst('Exception: ', '')}',
            );
          }
        }
      }
    });

    return ResultadoImportacaoCsv(
      tipoDetectado: tipoDetectado,
      importados: importados,
      ignoradosDuplicados: duplicadosIgnorados,
      atualizadosDuplicados: duplicadosAtualizados,
      erros: erros,
      mensagens: mensagens,
    );
  }

  Future<_StatusLinha> _aplicarGravacaoRegistro(
    DatabaseExecutor db, {
    required String tabela,
    required Map<String, dynamic> dados,
    required String? idExistente,
    required ImportDuplicatePolicy politicaDuplicados,
    required String nowIso,
  }) async {
    if (idExistente != null) {
      if (politicaDuplicados == ImportDuplicatePolicy.ignoreDuplicates) {
        return _StatusLinha.duplicado;
      }

      final dadosAtualizacao = Map<String, dynamic>.from(dados)
        ..['id'] = idExistente
        ..['updated_at'] = nowIso;
      dadosAtualizacao.remove('created_at');

      await db.update(
        tabela,
        dadosAtualizacao,
        where: 'id = ?',
        whereArgs: [idExistente],
      );
      return _StatusLinha.atualizado;
    }

    final inserido = await db.insert(
      tabela,
      dados,
      conflictAlgorithm: politicaDuplicados ==
              ImportDuplicatePolicy.ignoreDuplicates
          ? ConflictAlgorithm.ignore
          : ConflictAlgorithm.abort,
    );

    return inserido > 0 ? _StatusLinha.inserido : _StatusLinha.duplicado;
  }

  Future<_StatusLinha> _inserirVinculo(
    DatabaseExecutor db,
    List<dynamic> row,
    Map<String, int> cols,
    int linhaNum,
    ImportDuplicatePolicy politicaDuplicados,
  ) async {
    final now = DateHelper.nowIsoTimestamp();
    final idRaw = _valorPorColuna(row, cols, ['id'], -1);
    final id = idRaw.isNotEmpty ? idRaw : _uuid.v4();
    final veiculoId = _valorPorColuna(row, cols, ['veiculo_id'], 1);
    final motoristaRef = _valorPorColuna(
      row,
      cols,
      ['motorista_id', 'motorista_cpf', 'cpf'],
      2,
    );

    if (veiculoId.isEmpty || motoristaRef.isEmpty) {
      throw Exception('veiculo_id e motorista_id (ou cpf) são obrigatórios.');
    }

    final vExiste = await db.query(
      'veiculos',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [veiculoId],
      limit: 1,
    );
    if (vExiste.isEmpty) {
      throw Exception('Veículo não encontrado para veiculo_id=$veiculoId.');
    }

    final motoristaId = await _resolverMotoristaId(db, motoristaRef);
    if (motoristaId == null) {
      throw Exception(
        'Motorista não encontrado para referência="$motoristaRef".',
      );
    }

    final existenteId = await db.query(
      'vinculos',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final idExistente =
        existenteId.isNotEmpty ? existenteId.first['id'].toString() : null;

    final dataInicioRaw = _valorPorColuna(row, cols, ['data_inicio'], 3);
    final dataFimRaw = _valorPorColuna(row, cols, ['data_fim'], 4);
    final ativoRaw = _valorPorColuna(row, cols, ['ativo'], 5);
    final createdAt = _valorPorColuna(row, cols, ['created_at'], 6);
    final updatedAt = _valorPorColuna(row, cols, ['updated_at'], 7);
    final syncStatus =
        _toInt(_valorPorColuna(row, cols, ['sync_status'], 8)) ?? 0;

    final dataInicio = dataInicioRaw.isNotEmpty
        ? dataInicioRaw
        : DateHelper.dateToIso(DateTime.now());
    final ativo = _toInt(ativoRaw) ?? (dataFimRaw.isEmpty ? 1 : 0);

    final dadosVinculo = <String, dynamic>{
      'id': id,
      'veiculo_id': veiculoId,
      'motorista_id': motoristaId,
      'data_inicio': dataInicio,
      'data_fim': dataFimRaw.isEmpty ? null : dataFimRaw,
      'ativo': ativo,
      'created_at': createdAt.isNotEmpty ? createdAt : now,
      'updated_at': updatedAt.isNotEmpty ? updatedAt : now,
      'sync_status': syncStatus,
    };

    return _aplicarGravacaoRegistro(
      db,
      tabela: 'vinculos',
      dados: dadosVinculo,
      idExistente: idExistente,
      politicaDuplicados: politicaDuplicados,
      nowIso: now,
    );
  }

  Future<_StatusLinha> _inserirTributo(
    DatabaseExecutor db,
    List<dynamic> row,
    Map<String, int> cols,
    int linhaNum,
    ImportDuplicatePolicy politicaDuplicados,
  ) async {
    final now = DateHelper.nowIsoTimestamp();
    final idRaw = _valorPorColuna(row, cols, ['id'], -1);
    final id = idRaw.isNotEmpty ? idRaw : _uuid.v4();
    final veiculoId = _valorPorColuna(row, cols, ['veiculo_id'], 1);

    if (veiculoId.isEmpty) {
      throw Exception('veiculo_id é obrigatório.');
    }

    final vExiste = await db.query(
      'veiculos',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [veiculoId],
      limit: 1,
    );
    if (vExiste.isEmpty) {
      throw Exception('Veículo não encontrado para veiculo_id=$veiculoId.');
    }

    final existenteId = await db.query(
      'tributos',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final idExistente =
        existenteId.isNotEmpty ? existenteId.first['id'].toString() : null;

    final tipoTributoRaw = _valorPorColuna(row, cols, ['tipo_tributo'], 2);
    final anoExercicio =
        _toInt(_valorPorColuna(row, cols, ['ano_exercicio'], 3)) ??
            DateTime.now().year;
    final totalParcelas =
        _toInt(_valorPorColuna(row, cols, ['total_parcelas'], 4)) ?? 1;
    final valorTotal =
        _toDouble(_valorPorColuna(row, cols, ['valor_total'], 5)) ?? 0.0;
    final statusGeralRaw = _valorPorColuna(row, cols, ['status_geral'], 6);
    final createdAt = _valorPorColuna(row, cols, ['created_at'], 7);
    final updatedAt = _valorPorColuna(row, cols, ['updated_at'], 8);
    final syncStatus =
        _toInt(_valorPorColuna(row, cols, ['sync_status'], 9)) ?? 0;

    final dadosTributo = <String, dynamic>{
      'id': id,
      'veiculo_id': veiculoId,
      'tipo_tributo': tipoTributoRaw.isNotEmpty ? tipoTributoRaw : 'IPVA',
      'ano_exercicio': anoExercicio,
      'total_parcelas': totalParcelas < 1 ? 1 : totalParcelas,
      'valor_total': valorTotal,
      'status_geral': statusGeralRaw.isNotEmpty ? statusGeralRaw : 'Em Aberto',
      'created_at': createdAt.isNotEmpty ? createdAt : now,
      'updated_at': updatedAt.isNotEmpty ? updatedAt : now,
      'sync_status': syncStatus,
    };

    return _aplicarGravacaoRegistro(
      db,
      tabela: 'tributos',
      dados: dadosTributo,
      idExistente: idExistente,
      politicaDuplicados: politicaDuplicados,
      nowIso: now,
    );
  }

  Future<_StatusLinha> _inserirParcela(
    DatabaseExecutor db,
    List<dynamic> row,
    Map<String, int> cols,
    int linhaNum,
    ImportDuplicatePolicy politicaDuplicados,
  ) async {
    final now = DateHelper.nowIsoTimestamp();
    final idRaw = _valorPorColuna(row, cols, ['id'], -1);
    final id = idRaw.isNotEmpty ? idRaw : _uuid.v4();
    final tributoId = _valorPorColuna(row, cols, ['tributo_id'], 1);

    if (tributoId.isEmpty) {
      throw Exception('tributo_id é obrigatório.');
    }

    final tExiste = await db.query(
      'tributos',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [tributoId],
      limit: 1,
    );
    if (tExiste.isEmpty) {
      throw Exception('Tributo pai não encontrado para tributo_id=$tributoId.');
    }

    final existenteId = await db.query(
      'tributo_parcelas',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final idExistente =
        existenteId.isNotEmpty ? existenteId.first['id'].toString() : null;

    final numeroParcela =
        _toInt(_valorPorColuna(row, cols, ['numero_parcela'], 2)) ?? 1;
    final valorParcela =
        _toDouble(_valorPorColuna(row, cols, ['valor_parcela'], 3)) ?? 0.0;
    final dataVencimentoRaw =
        _valorPorColuna(row, cols, ['data_vencimento'], 4);
    final dataPagamentoRaw =
        _valorPorColuna(row, cols, ['data_pagamento'], 5);
    final statusRaw = _valorPorColuna(row, cols, ['status'], 6);
    final createdAt = _valorPorColuna(row, cols, ['created_at'], 7);
    final updatedAt = _valorPorColuna(row, cols, ['updated_at'], 8);
    final syncStatus =
        _toInt(_valorPorColuna(row, cols, ['sync_status'], 9)) ?? 0;

    final dataVencimento = dataVencimentoRaw.isNotEmpty
        ? dataVencimentoRaw
        : DateHelper.dateToIso(DateTime.now().add(const Duration(days: 30)));

    final dadosParcela = <String, dynamic>{
      'id': id,
      'tributo_id': tributoId,
      'numero_parcela': numeroParcela < 1 ? 1 : numeroParcela,
      'valor_parcela': valorParcela,
      'data_vencimento': dataVencimento,
      'data_pagamento': dataPagamentoRaw.isEmpty ? null : dataPagamentoRaw,
      'status': statusRaw.isNotEmpty
          ? statusRaw
          : (dataPagamentoRaw.isNotEmpty ? 'Pago' : 'Pendente'),
      'created_at': createdAt.isNotEmpty ? createdAt : now,
      'updated_at': updatedAt.isNotEmpty ? updatedAt : now,
      'sync_status': syncStatus,
    };

    return _aplicarGravacaoRegistro(
      db,
      tabela: 'tributo_parcelas',
      dados: dadosParcela,
      idExistente: idExistente,
      politicaDuplicados: politicaDuplicados,
      nowIso: now,
    );
  }

  Future<_StatusLinha> _inserirVeiculo(
    DatabaseExecutor db,
    List<dynamic> row,
    Map<String, int> cols,
    int linhaNum,
    ImportDuplicatePolicy politicaDuplicados,
  ) async {
    final now = DateHelper.nowIsoTimestamp();
    final idRaw = _valorPorColuna(row, cols, ['id'], -1);
    final id = idRaw.isNotEmpty ? idRaw : _uuid.v4();
    final placaRaw = _valorPorColuna(row, cols, ['placa'], 1);
    final placa = Validators.normalizarPlaca(placaRaw);

    if (placa.isEmpty || !Validators.validarPlaca(placa)) {
      throw Exception('Placa inválida ("$placaRaw").');
    }

    final existentePlaca = await db.query(
      'veiculos',
      where: 'placa = ?',
      whereArgs: [placa],
      limit: 1,
    );
    Map<String, Object?>? registroExistente =
        existentePlaca.isNotEmpty ? existentePlaca.first : null;

    if (registroExistente == null) {
      final existenteId = await db.query(
        'veiculos',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existenteId.isNotEmpty) {
        registroExistente = existenteId.first;
      }
    }

    final String? idExistente = registroExistente?['id']?.toString();

    final modeloRaw = _valorPorColuna(row, cols, ['modelo'], 2);
    final ano = _toInt(
          _valorPorColuna(
            row,
            cols,
            ['ano', 'ano de fabricação', 'ano de fabricacao', 'ano_fabricacao'],
            3,
          ),
        ) ??
        (registroExistente?['ano'] as num?)?.toInt() ??
        DateTime.now().year;

    final tipoRaw =
        _valorPorColuna(row, cols, ['tipo', 'veiculos', 'categoria'], 4);
    final capacidade = _toInt(
      _valorPorColuna(row, cols, ['capacidade', 'cap', 'lotacao'], -1),
    );
    final valorVenal = _toDouble(
      _valorPorColuna(row, cols, ['valor_venal', 'valor venal'], -1),
    );
    final ufRaw = _valorPorColuna(
      row,
      cols,
      ['uf_emplacamento', 'estado', 'uf'],
      -1,
    );

    final statusRaw = _valorPorColuna(row, cols, ['status'], 5);
    final tacografoRaw =
        _valorPorColuna(row, cols, ['validade_tacografo', 'tacografo'], 6);
    final vistoriaRaw =
        _valorPorColuna(row, cols, ['data_vistoria', 'vistoria'], 7);
    final renavam =
        _normalizarRenavam(_valorPorColuna(row, cols, ['renavam'], -1));
    final createdAt = _valorPorColuna(row, cols, ['created_at'], 8);
    final updatedAt = _valorPorColuna(row, cols, ['updated_at'], 9);
    final syncStatus =
        _toInt(_valorPorColuna(row, cols, ['sync_status'], 10)) ?? 0;

    // Se o registro já existe no banco e a planilha complementar não traz modelo/vistoria/tacógrafo, preserva os existentes
    final modeloFinal = modeloRaw.isNotEmpty
        ? modeloRaw
        : (registroExistente?['modelo']?.toString().isNotEmpty == true
            ? registroExistente!['modelo'].toString()
            : (tipoRaw.isNotEmpty ? tipoRaw.toUpperCase() : 'Veículo $placa'));

    final tipoFinal = tipoRaw.isNotEmpty
        ? tipoRaw.toUpperCase()
        : (registroExistente?['tipo']?.toString() ?? 'Outro');

    final statusFinal = statusRaw.isNotEmpty
        ? statusRaw
        : (registroExistente?['status']?.toString() ?? 'Ativo');

    final tacografoFinal = tacografoRaw.isNotEmpty
        ? tacografoRaw
        : registroExistente?['validade_tacografo']?.toString();

    final vistoriaFinal = vistoriaRaw.isNotEmpty
        ? vistoriaRaw
        : (registroExistente?['data_vistoria']?.toString() ??
            DateHelper.dateToIso(DateTime.now().add(const Duration(days: 180))));

    final dadosVeiculo = <String, dynamic>{
      'id': id,
      'placa': placa,
      'modelo': modeloFinal,
      'ano': ano,
      'tipo': tipoFinal,
      'capacidade': capacidade ?? (registroExistente?['capacidade'] as num?)?.toInt(),
      'valor_venal':
          valorVenal ?? (registroExistente?['valor_venal'] as num?)?.toDouble(),
      'uf_emplacamento': ufRaw.isNotEmpty
          ? ufRaw.toUpperCase()
          : registroExistente?['uf_emplacamento']?.toString(),
      'status': statusFinal,
      'validade_tacografo': tacografoFinal,
      'data_vistoria': vistoriaFinal,
      'created_at': createdAt.isNotEmpty ? createdAt : now,
      'updated_at': updatedAt.isNotEmpty ? updatedAt : now,
      'sync_status': syncStatus,
    };

    if (renavam.isNotEmpty && cols.containsKey('renavam')) {
      dadosVeiculo['renavam'] = renavam;
    }

    return _aplicarGravacaoRegistro(
      db,
      tabela: 'veiculos',
      dados: dadosVeiculo,
      idExistente: idExistente,
      politicaDuplicados: politicaDuplicados,
      nowIso: now,
    );
  }

  Future<_StatusLinha> _inserirMotorista(
    DatabaseExecutor db,
    List<dynamic> row,
    Map<String, int> cols,
    int linhaNum,
    ImportDuplicatePolicy politicaDuplicados,
  ) async {
    final now = DateHelper.nowIsoTimestamp();
    final idRaw = _valorPorColuna(row, cols, ['id'], -1);
    final id = idRaw.isNotEmpty ? idRaw : _uuid.v4();
    final nomeRaw = _valorPorColuna(row, cols, ['nome'], 1);
    final cpfRaw = _valorPorColuna(row, cols, ['cpf'], 2);
    final cpfNormalizado = _normalizarCpfComZeroEsquerda(cpfRaw);
    final cpf = Validators.limparCpf(cpfNormalizado).isNotEmpty
        ? Validators.limparCpf(cpfNormalizado)
        : cpfNormalizado;

    if (cpf.isEmpty || !Validators.validarCpf(cpf)) {
      throw Exception('CPF inválido ("$cpfRaw").');
    }

    final existenteCpf = await db.query(
      'motoristas',
      columns: ['id'],
      where: 'cpf = ?',
      whereArgs: [cpf],
      limit: 1,
    );
    String? idExistente =
        existenteCpf.isNotEmpty ? existenteCpf.first['id'].toString() : null;

    if (idExistente == null) {
      final existenteId = await db.query(
        'motoristas',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existenteId.isNotEmpty) {
        idExistente = existenteId.first['id'].toString();
      }
    }

    final telefoneRaw = _valorPorColuna(row, cols, ['telefone'], 3);
    final catRaw =
        _valorPorColuna(row, cols, ['categoria_cnh', 'categoria'], 4);
    final registroCnh = _normalizarCnhComZeroEsquerda(
      _valorPorColuna(row, cols, ['registro_cnh', 'numero_cnh', 'cnh'], -1),
    );
    final valCnhRaw = _valorPorColuna(row, cols, ['validade_cnh'], 5);
    final valToxRaw = _valorPorColuna(
      row,
      cols,
      ['validade_toxicologico', 'toxicologico'],
      6,
    );
    final statusRaw = _valorPorColuna(row, cols, ['status'], 7);
    final perfilRaw = _valorPorColuna(row, cols, ['perfil_acesso'], 8);
    final createdAt = _valorPorColuna(row, cols, ['created_at'], 9);
    final updatedAt = _valorPorColuna(row, cols, ['updated_at'], 10);
    final syncStatus =
        _toInt(_valorPorColuna(row, cols, ['sync_status'], 11)) ?? 0;

    final dadosMotorista = <String, dynamic>{
      'id': id,
      'nome': nomeRaw.isEmpty ? 'Motorista $cpf' : nomeRaw,
      'cpf': cpf,
      'telefone': telefoneRaw.isEmpty ? '' : telefoneRaw,
      'categoria_cnh': catRaw.isNotEmpty ? catRaw.toUpperCase() : 'D',
      'validade_cnh': valCnhRaw.isEmpty
          ? DateHelper.dateToIso(DateTime.now().add(const Duration(days: 180)))
          : valCnhRaw,
      'validade_toxicologico': valToxRaw.isEmpty ? null : valToxRaw,
      'status': statusRaw.isNotEmpty ? statusRaw : 'Ativo',
      'perfil_acesso': perfilRaw.isNotEmpty ? perfilRaw : 'motorista',
      'created_at': createdAt.isNotEmpty ? createdAt : now,
      'updated_at': updatedAt.isNotEmpty ? updatedAt : now,
      'sync_status': syncStatus,
    };

    if (registroCnh.isNotEmpty &&
        (cols.containsKey('registro_cnh') ||
            cols.containsKey('numero_cnh') ||
            cols.containsKey('cnh'))) {
      dadosMotorista['registro_cnh'] = registroCnh;
    }

    return _aplicarGravacaoRegistro(
      db,
      tabela: 'motoristas',
      dados: dadosMotorista,
      idExistente: idExistente,
      politicaDuplicados: politicaDuplicados,
      nowIso: now,
    );
  }

  /// Seleciona e restaura um arquivo .json de backup ou import_por_tabela.json.
  Future<ResultadoImportacaoCsv> restaurarBackupJson({
    ImportDuplicatePolicy politicaDuplicados =
        ImportDuplicatePolicy.ignoreDuplicates,
  }) async {
    final conteudo = await _selecionarArquivo(extensoesPermitidas: ['json']);
    if (conteudo == null) {
      return const ResultadoImportacaoCsv(
        tipoDetectado: 'Backup JSON',
        importados: 0,
        ignoradosDuplicados: 0,
        atualizadosDuplicados: 0,
        erros: 0,
        mensagens: ['Seleção de arquivo de backup cancelada.'],
      );
    }

    return _importarConteudoJson(
      conteudo,
      rotulo: 'Backup / Carga JSON',
      politicaDuplicados: politicaDuplicados,
    );
  }

  Future<ResultadoImportacaoCsv> _importarConteudoJson(
    String conteudo, {
    required String rotulo,
    required ImportDuplicatePolicy politicaDuplicados,
  }) async {
    final dynamic decoded = jsonDecode(conteudo);
    if (decoded is! Map<String, dynamic>) {
      throw Exception(
        'Formato JSON inválido: esperado objeto raiz com as tabelas.',
      );
    }

    const ordemTabelas = [
      'veiculos',
      'motoristas',
      'vinculos',
      'tributos',
      'tributo_parcelas',
    ];

    int importados = 0;
    int duplicadosIgnorados = 0;
    int duplicadosAtualizados = 0;
    int erros = 0;
    final mensagens = <String>[];

    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = ON');

      for (final tabela in ordemTabelas) {
        final lista = decoded[tabela];
        if (lista is! List) continue;

        for (int i = 0; i < lista.length; i++) {
          final item = lista[i];
          if (item is! Map) continue;

          final cols = <String, int>{};
          final row = <dynamic>[];
          int idx = 0;
          item.forEach((k, v) {
            cols[k.toString().toLowerCase()] = idx;
            row.add(v);
            idx++;
          });

          try {
            _StatusLinha st;
            if (tabela == 'veiculos') {
              st = await _inserirVeiculo(
                txn,
                row,
                cols,
                i + 1,
                politicaDuplicados,
              );
            } else if (tabela == 'motoristas') {
              st = await _inserirMotorista(
                txn,
                row,
                cols,
                i + 1,
                politicaDuplicados,
              );
            } else if (tabela == 'vinculos') {
              st = await _inserirVinculo(
                txn,
                row,
                cols,
                i + 1,
                politicaDuplicados,
              );
            } else if (tabela == 'tributos') {
              st = await _inserirTributo(
                txn,
                row,
                cols,
                i + 1,
                politicaDuplicados,
              );
            } else {
              st = await _inserirParcela(
                txn,
                row,
                cols,
                i + 1,
                politicaDuplicados,
              );
            }

            if (st == _StatusLinha.inserido) {
              importados++;
            } else if (st == _StatusLinha.atualizado) {
              duplicadosAtualizados++;
            } else if (st == _StatusLinha.duplicado) {
              duplicadosIgnorados++;
            }
          } catch (e) {
            erros++;
            if (mensagens.length < 25) {
              mensagens.add(
                '$tabela[${i + 1}]: ${e.toString().replaceFirst('Exception: ', '')}',
              );
            }
          }
        }
      }
    });

    return ResultadoImportacaoCsv(
      tipoDetectado: rotulo,
      importados: importados,
      ignoradosDuplicados: duplicadosIgnorados,
      atualizadosDuplicados: duplicadosAtualizados,
      erros: erros,
      mensagens: mensagens,
    );
  }

  /// Exporta backup completo do SQLite em JSON e abre o compartilhamento nativo do Android.
  Future<void> exportarBackupJson() async {
    final db = await _dbHelper.database;

    final backup = {
      'app': 'gestao_de_frotas',
      'versao_schema': 3,
      'gerado_em': DateHelper.nowIsoTimestamp(),
      'veiculos': await db.query('veiculos'),
      'motoristas': await db.query('motoristas'),
      'vinculos': await db.query('vinculos'),
      'tributos': await db.query('tributos'),
      'tributo_parcelas': await db.query('tributo_parcelas'),
    };

    final dir = await getTemporaryDirectory();
    final nomeArquivo =
        'backup_frotas_${DateTime.now().millisecondsSinceEpoch}.json';
    final arquivo = File('${dir.path}/$nomeArquivo');
    await arquivo.writeAsString(
      const JsonEncoder.withIndent('  ').convert(backup),
      encoding: utf8,
    );

    await Share.shareXFiles(
      [XFile(arquivo.path)],
      text: 'Backup Gestão de Frotas',
    );
  }
}

enum _StatusLinha { inserido, atualizado, duplicado }
