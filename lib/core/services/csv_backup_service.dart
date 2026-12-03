import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database/database_helper.dart';
import '../../data/models/motorista_model.dart';
import '../../data/models/veiculo_model.dart';
import '../../data/repositories/motorista_repository.dart';
import '../../data/repositories/veiculo_repository.dart';
import '../utils/date_helper.dart';
import '../utils/validators.dart';

class ResultadoImportacaoCsv {
  final int importados;
  final int ignoradosDuplicados;
  final int erros;
  final List<String> mensagens;

  const ResultadoImportacaoCsv({
    required this.importados,
    required this.ignoradosDuplicados,
    required this.erros,
    required this.mensagens,
  });
}

class CsvBackupService {
  final VeiculoRepository _veiculoRepo = VeiculoRepository();
  final MotoristaRepository _motoristaRepo = MotoristaRepository();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  String _limparCelula(dynamic valor) {
    if (valor == null) return '';
    final s = valor.toString().replaceAll('\uFEFF', '').trim();
    if (s.isEmpty) return '';
    final lower = s.toLowerCase();
    if (lower == 'null' || lower == 'nan' || lower == 'none') return '';
    return s;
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
    if (indiceColunas.isEmpty && indiceFallback >= 0 && indiceFallback < row.length) {
      return _limparCelula(row[indiceFallback]);
    }
    return '';
  }

  /// Lê um arquivo CSV selecionado pelo usuário.
  /// Suporta tanto CSVs com coluna `id` (ex.: veiculos_limpo.csv / motoristas_limpo.csv)
  /// quanto CSVs sem `id` no formato:
  /// - Veículos: placa,modelo,ano,tipo,status,data_vistoria,validade_tacografo
  /// - Motoristas: nome,cpf,telefone,categoria_cnh,validade_cnh,validade_toxicologico,status
  Future<ResultadoImportacaoCsv> importarCsv({required bool isVeiculo}) async {
    debugPrint('Abrindo FilePicker para importar ${isVeiculo ? "veiculos" : "motoristas"}...');

    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      debugPrint('FilePicker retornou nulo ou vazio.');
      return const ResultadoImportacaoCsv(
        importados: 0,
        ignoradosDuplicados: 0,
        erros: 0,
        mensagens: ['Seleção de arquivo cancelada.'],
      );
    }

    final file = result.files.first;
    final nomeArquivo = file.name.toLowerCase();
    if (!nomeArquivo.endsWith('.csv') && !nomeArquivo.endsWith('.txt')) {
      throw Exception('Selecione um arquivo .csv válido (arquivo escolhido: ${file.name}).');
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
      throw Exception('O arquivo CSV está vazio.');
    }

    final primeiraLinha = conteudo.split('\n').first;
    final separador = primeiraLinha.contains(';') && !primeiraLinha.contains(',') ? ';' : ',';

    final linhas = const CsvToListConverter(eol: '\n').convert(
      conteudo,
      fieldDelimiter: separador,
    );

    if (linhas.isEmpty) {
      throw Exception('O arquivo CSV não contém linhas válidas.');
    }

    int importados = 0;
    int duplicados = 0;
    int erros = 0;
    final mensagens = <String>[];

    final primeira = linhas.first.map((e) => _limparCelula(e).toLowerCase()).toList();
    final temCabecalho = primeira.contains('placa') ||
        primeira.contains('cpf') ||
        primeira.contains('nome') ||
        primeira.contains('modelo');

    final Map<String, int> mapaColunas = {};
    if (temCabecalho) {
      for (int c = 0; c < primeira.length; c++) {
        if (primeira[c].isNotEmpty) {
          mapaColunas[primeira[c]] = c;
        }
      }
    }

    final inicioIdx = temCabecalho ? 1 : 0;

    for (int i = inicioIdx; i < linhas.length; i++) {
      final row = linhas[i];
      if (row.isEmpty || row.every((c) => _limparCelula(c).isEmpty)) continue;

      try {
        if (isVeiculo) {
          final idCsv = _valorPorColuna(row, mapaColunas, ['id'], -1);
          final placaRaw = _valorPorColuna(row, mapaColunas, ['placa'], 0);
          final placa = Validators.normalizarPlaca(placaRaw);

          if (placa.isEmpty || !Validators.validarPlaca(placa)) {
            erros++;
            if (mensagens.length < 20) {
              mensagens.add('Linha ${i + 1}: placa inválida ("$placaRaw").');
            }
            continue;
          }

          final existente = await _veiculoRepo.buscarPorPlaca(placa);
          if (existente != null) {
            duplicados++;
            continue;
          }

          final modeloRaw = _valorPorColuna(row, mapaColunas, ['modelo'], 1);
          final anoRaw = _valorPorColuna(row, mapaColunas, ['ano'], 2);
          final tipoRaw = _valorPorColuna(row, mapaColunas, ['tipo'], 3);
          final statusRaw = _valorPorColuna(row, mapaColunas, ['status'], 4);
          final vistoriaRaw = _valorPorColuna(
            row,
            mapaColunas,
            ['data_vistoria', 'vistoria'],
            5,
          );
          final tacografoRaw = _valorPorColuna(
            row,
            mapaColunas,
            ['validade_tacografo', 'tacografo'],
            6,
          );

          final ano = int.tryParse(anoRaw) ?? DateTime.now().year;
          final tipo = tipoRaw.isNotEmpty ? tipoRaw : 'Outro';
          final status = statusRaw.isNotEmpty ? statusRaw : 'Ativo';
          final vistoria = vistoriaRaw.isNotEmpty
              ? vistoriaRaw
              : DateHelper.dateToIso(DateTime.now().add(const Duration(days: 180)));
          final tacografo = tacografoRaw.isNotEmpty ? tacografoRaw : null;

          final now = DateHelper.nowIsoTimestamp();
          await _veiculoRepo.salvar(
            VeiculoModel(
              id: idCsv,
              placa: placa,
              modelo: modeloRaw.isEmpty ? 'Veículo $placa' : modeloRaw,
              ano: ano,
              tipo: tipo,
              status: status,
              dataVistoria: vistoria,
              validadeTacografo: tacografo,
              createdAt: now,
              updatedAt: now,
            ),
          );
          importados++;
        } else {
          final idCsv = _valorPorColuna(row, mapaColunas, ['id'], -1);
          final nomeRaw = _valorPorColuna(row, mapaColunas, ['nome'], 0);
          final cpfRaw = _valorPorColuna(row, mapaColunas, ['cpf'], 1);
          final cpf = Validators.limparCpf(cpfRaw);

          if (cpf.isEmpty || !Validators.validarCpf(cpf)) {
            erros++;
            if (mensagens.length < 20) {
              mensagens.add('Linha ${i + 1}: CPF inválido ("$cpfRaw").');
            }
            continue;
          }

          final existente = await _motoristaRepo.buscarPorCpf(cpf);
          if (existente != null) {
            duplicados++;
            continue;
          }

          final telefoneRaw = _valorPorColuna(row, mapaColunas, ['telefone'], 2);
          final catRaw = _valorPorColuna(
            row,
            mapaColunas,
            ['categoria_cnh', 'categoria'],
            3,
          );
          final valCnhRaw = _valorPorColuna(
            row,
            mapaColunas,
            ['validade_cnh'],
            4,
          );
          final valToxRaw = _valorPorColuna(
            row,
            mapaColunas,
            ['validade_toxicologico', 'toxicologico'],
            5,
          );
          final statusRaw = _valorPorColuna(row, mapaColunas, ['status'], 6);

          final telefone = telefoneRaw.isNotEmpty ? telefoneRaw : '';
          final cat = catRaw.isNotEmpty ? catRaw.toUpperCase() : 'D';
          final valCnh = valCnhRaw.isNotEmpty
              ? valCnhRaw
              : DateHelper.dateToIso(DateTime.now().add(const Duration(days: 180)));
          final valTox = valToxRaw.isNotEmpty ? valToxRaw : null;
          final status = statusRaw.isNotEmpty ? statusRaw : 'Ativo';

          final now = DateHelper.nowIsoTimestamp();
          await _motoristaRepo.salvar(
            MotoristaModel(
              id: idCsv,
              nome: nomeRaw.isEmpty ? 'Motorista $cpf' : nomeRaw,
              cpf: cpf,
              telefone: telefone,
              categoriaCnh: cat,
              validadeCnh: valCnh,
              validadeToxicologico: valTox,
              status: status,
              createdAt: now,
              updatedAt: now,
            ),
          );
          importados++;
        }
      } catch (e) {
        erros++;
        if (mensagens.length < 20) {
          mensagens.add('Linha ${i + 1}: ${e.toString().replaceFirst('Exception: ', '')}');
        }
      }
    }

    return ResultadoImportacaoCsv(
      importados: importados,
      ignoradosDuplicados: duplicados,
      erros: erros,
      mensagens: mensagens,
    );
  }

  /// Exporta backup completo do SQLite em JSON e abre o compartilhamento nativo do Android
  Future<void> exportarBackupJson() async {
    final db = await _dbHelper.database;

    final backup = {
      'app': 'gestao_de_frotas',
      'versao_schema': 1,
      'gerado_em': DateHelper.nowIsoTimestamp(),
      'veiculos': await db.query('veiculos'),
      'motoristas': await db.query('motoristas'),
      'vinculos': await db.query('vinculos'),
      'tributos': await db.query('tributos'),
      'tributo_parcelas': await db.query('tributo_parcelas'),
    };

    final dir = await getTemporaryDirectory();
    final nomeArquivo = 'backup_frotas_${DateTime.now().millisecondsSinceEpoch}.json';
    final arquivo = File('${dir.path}/$nomeArquivo');
    await arquivo.writeAsString(const JsonEncoder.withIndent('  ').convert(backup), encoding: utf8);

    await Share.shareXFiles(
      [XFile(arquivo.path)],
      text: 'Backup Gestão de Frotas',
    );
  }
}
