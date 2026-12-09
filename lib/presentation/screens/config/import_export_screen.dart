import 'package:flutter/material.dart';
import '../../../core/services/csv_backup_service.dart';
import '../../../data/database/database_helper.dart';
import '../../../data/repositories/configuracao_repository.dart';
import '../../widgets/parametros_conformidade_card.dart';

class ImportExportScreen extends StatefulWidget {
  const ImportExportScreen({super.key});

  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  final _service = CsvBackupService();
  final _configRepo =
      ConfiguracaoRepository(() => DatabaseHelper.instance.database);

  bool _processando = false;
  ImportDuplicatePolicy _politicaDuplicados =
      ImportDuplicatePolicy.ignoreDuplicates;
  ResultadoImportacaoCsv? _ultimoResultado;

  Future<void> _executarImportacaoInteligente() async {
    setState(() => _processando = true);
    try {
      final res = await _service.importarArquivoInteligente(
        politicaDuplicados: _politicaDuplicados,
      );
      if (!mounted) return;
      final cancelado = res.tipoDetectado == 'Cancelado';

      setState(() {
        if (!cancelado) {
          _ultimoResultado = res;
        }
        _processando = false;
      });

      if (cancelado) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhum arquivo selecionado.')),
        );
      }
    } catch (e, st) {
      debugPrint('Erro na importação inteligente: $e\n$st');
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _restaurarBackup() async {
    setState(() => _processando = true);
    try {
      final res = await _service.restaurarBackupJson(
        politicaDuplicados: _politicaDuplicados,
      );
      if (!mounted) return;
      final cancelado = res.importados == 0 &&
          res.ignoradosDuplicados == 0 &&
          res.atualizadosDuplicados == 0 &&
          res.erros == 0 &&
          res.mensagens.any((m) => m.contains('cancelada'));

      setState(() {
        if (!cancelado) {
          _ultimoResultado = res;
        }
        _processando = false;
      });

      if (cancelado) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restauração de backup cancelada.')),
        );
      } else
