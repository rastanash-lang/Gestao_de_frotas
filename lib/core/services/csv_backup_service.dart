import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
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

  /// Lê um arquivo CSV selecionado pelo usuário.
  /// Formato esperado de Veículos: placa,modelo,ano,tipo,status,data_vistoria,validade_tacografo
  /// Formato esperado de Motoristas: nome,cpf,telefone,categoria_cnh,validade_cnh,validade_toxicologico,status
  Future<ResultadoImportacaoCsv> importarCsv({required bool isVeiculo}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return const ResultadoImportacaoCsv(
        importados: 0,
        ignoradosDuplicados: 0,
        erros: 0,
        mensagens: ['Seleção de arquivo cancelada.'],
      );
    }

    final file = result.files.first;
    String conteudo;
    if (file.bytes != null) {
      conteudo = utf8.decode(file.bytes!, allowMalformed: true);
    } else if (file.path != null) {
      conteudo = await File(file.path!).readAsString(encoding: utf8);
    } else {
      throw Exception('Não foi possível ler o arquivo selecionado.');
    }

    final separador = conteudo.contains(';') && !conteudo.contains(',') ? ';' : ',';
    final linhas = const CsvToListConverter(eol: '\n').convert(
      conteudo.replaceAll('\r\n', '\n'),
      fieldDelimiter: separador,
    );

    if (linhas.isEmpty) {
      throw Exception('O arquivo CSV está vazio.');
    }

    int importados = 0;
    int duplicados = 0;
    int erros = 0;
    final mensagens = <String>[];

    // Se a primeira linha parecer cabeçalho, pula
    final primeira = linhas.first.map((e) => e.toString().trim().toLowerCase()).toList();
    final temCabecalho = primeira.contains('placa') || primeira.contains('cpf') || primeira.contains('nome');
    final inicioIdx = temCabecalho ? 1 : 0;

    for (int i = inicioIdx; i < linhas.length; i++) {
      final row = linhas[i];
      if (row.isEmpty || row.every((c) => c.toString().trim().isEmpty)) continue;

      try {
        if (isVeiculo) {
          if (row.length < 2) {
            erros++;
            mensagens.add('Linha ${i + 1}: dados insuficientes para veículo.');
            continue;
          }

          final placa = Validators.normalizarPlaca(row[0].toString());
          if (!Validators.validarPlaca(placa)) {
            erros++;
            mensagens.add('Linha ${i + 1}: placa inválida (${row[0]}).');
            continue;
          }

          final existente = await _veiculoRepo.buscarPorPlaca(placa);
          if (existente != null) {
            duplicados++;
            continue;
          }

          final modelo = row[1].toString().trim();
          final ano = row.length > 2 ? (int.tryParse(row[2].toString().trim()) ?? DateTime.now().year) : DateTime.now().year;
          final tipo = row.length > 3 && row[3].toString().trim().isNotEmpty ? row[3].toString().trim() : 'Caminhão';
          final status = row.length > 4 && row[4].toString().trim().isNotEmpty ? row[4].toString().trim() : 'Ativo';
          final vistoria = row.length > 5 && row[5].toString().trim().isNotEmpty
              ? row[5].toString().trim()
              : DateHelper.dateToIso(DateTime.now().add(const Duration(days: 180)));
          final tacografo = row.length > 6 && row[6].toString().trim().isNotEmpty
              ? row[6].toString().trim()
              : null;

          final now = DateHelper.nowIsoTimestamp();
          await _veiculoRepo.salvar(
            VeiculoModel(
              id: '',
              placa: placa,
              modelo: modelo.isEmpty ? 'Veículo $placa' : modelo,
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
          if (row.length < 2) {
            erros++;
            mensagens.add('Linha ${i + 1}: dados insuficientes para motorista.');
            continue;
          }

          final nome = row[0].toString().trim();
          final cpf = Validators.limparCpf(row[1].toString());
          if (!Validators.validarCpf(cpf)) {
            erros++;
            mensagens.add('Linha ${i + 1}: CPF inválido (${row[1]}).');
            continue;
          }

          final existente = await _motoristaRepo.buscarPorCpf(cpf);
          if (existente != null) {
            duplicados++;
            continue;
          }

          final telefone = row.length > 2 && row[2].toString().trim().isNotEmpty ? row[2].toString().trim() : '-';
          final cat = row.length > 3 && row[3].toString().trim().isNotEmpty ? row[3].toString().trim().toUpperCase() : 'D';
          final valCnh = row.length > 4 && row[4].toString().trim().isNotEmpty
              ? row[4].toString().trim()
              : DateHelper.dateToIso(DateTime.now().add(const Duration(days: 180)));
          final valTox = row.length > 5 && row[5].toString().trim().isNotEmpty
              ? row[5].toString().trim()
              : null;
          final status = row.length > 6 && row[6].toString().trim().isNotEmpty ? row[6].toString().trim() : 'Ativo';

          final now = DateHelper.nowIsoTimestamp();
          await _motoristaRepo.salvar(
            MotoristaModel(
              id: '',
              nome: nome.isEmpty ? 'Motorista $cpf' : nome,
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
        mensagens.add('Linha ${i + 1}: ${e.toString().replaceFirst('Exception: ', '')}');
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
