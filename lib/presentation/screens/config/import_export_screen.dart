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
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Backup processado: ${res.importados} importados, '
              '${res.atualizadosDuplicados} atualizados, '
              '${res.ignoradosDuplicados} ignorados.',
            ),
          ),
        );
      }
    } catch (e, st) {
      debugPrint('Erro ao restaurar backup: $e\n$st');
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao restaurar backup: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _exportarBackup() async {
    setState(() => _processando = true);
    try {
      await _service.exportarBackupJson();
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup JSON gerado para compartilhamento/salvamento.'),
        ),
      );
    } catch (e, st) {
      debugPrint('Erro ao exportar backup: $e\n$st');
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao exportar backup: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = _ultimoResultado;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações e Backup'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ParametrosConformidadeCard(
            repository: _configRepo,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Importação Inteligente (CSV / JSON)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Selecione o arquivo CSV de Vínculos, Tributos ou Parcelas (ou Veículos/Motoristas / JSON). '
                    'O sistema identifica o destino automaticamente, valida vínculos com registros existentes e aplica a política de duplicidade escolhida.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Política de registros duplicados (RN04):',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ImportDuplicatePolicy>(
                    segments: const [
                      ButtonSegment<ImportDuplicatePolicy>(
                        value: ImportDuplicatePolicy.ignoreDuplicates,
                        label: Text('Ignorar duplicados'),
                        icon: Icon(Icons.block),
                      ),
                      ButtonSegment<ImportDuplicatePolicy>(
                        value: ImportDuplicatePolicy.updateExisting,
                        label: Text('Atualizar existentes'),
                        icon: Icon(Icons.sync),
                      ),
                    ],
                    selected: <ImportDuplicatePolicy>{_politicaDuplicados},
                    onSelectionChanged: _processando
                        ? null
                        : (selecao) {
                            if (selecao.isNotEmpty) {
                              setState(
                                () => _politicaDuplicados = selecao.first,
                              );
                            }
                          },
                  ),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed:
                        _processando ? null : _executarImportacaoInteligente,
                    icon: _processando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_fix_high),
                    label: Text(
                      _processando
                          ? 'Processando...'
                          : 'Importar Arquivo (Detecção Automática)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Backup e Restauração (JSON)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Salve/compartilhe um backup completo do banco local ou restaure dados a partir de um arquivo .json.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: _processando ? null : _exportarBackup,
                        icon: _processando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.backup),
                        label: Text(
                          _processando
                              ? 'Processando...'
                              : 'Exportar Backup (.json)',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _processando ? null : _restaurarBackup,
                        icon: const Icon(Icons.restore),
                        label: const Text('Restaurar Backup (.json)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (res != null) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resultado da Operação',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text('Destino detectado: ${res.tipoDetectado}'),
                    const SizedBox(height: 6),
                    Text('Importados: ${res.importados}'),
                    Text('Duplicados atualizados: ${res.atualizadosDuplicados}'),
                    Text('Duplicados ignorados: ${res.ignoradosDuplicados}'),
                    Text('Erros: ${res.erros}'),
                    if (res.mensagens.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...res.mensagens.map(
                        (m) => Text(
                          '• $m',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
