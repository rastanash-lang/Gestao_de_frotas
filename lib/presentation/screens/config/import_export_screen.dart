import 'package:flutter/material.dart';
import '../../../core/services/csv_backup_service.dart';

class ImportExportScreen extends StatefulWidget {
  const ImportExportScreen({super.key});

  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  final _service = CsvBackupService();
  bool _processando = false;
  ResultadoImportacaoCsv? _ultimoResultado;

  Future<void> _executarImportacao({required bool isVeiculo}) async {
    setState(() => _processando = true);
    try {
      final res = await _service.importarCsv(isVeiculo: isVeiculo);
      if (!mounted) return;
      final cancelado = res.importados == 0 &&
          res.ignoradosDuplicados == 0 &&
          res.erros == 0 &&
          res.mensagens.contains('Seleção de arquivo cancelada.');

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
      debugPrint('Erro na importação CSV: $e\n$st');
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

  Future<void> _exportarBackup() async {
    setState(() => _processando = true);
    try {
      await _service.exportarBackupJson();
      if (!mounted) return;
      setState(() => _processando = false);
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
        title: const Text('Importação CSV e Backup'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Carga Inicial via CSV',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Colunas Veículos: placa,modelo,ano,tipo,status,data_vistoria,validade_tacografo\n'
                    'Colunas Motoristas: nome,cpf,telefone,categoria_cnh,validade_cnh,validade_toxicologico,status\n'
                    'Datas no formato AAAA-MM-DD. Duplicidades são ignoradas automaticamente.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: _processando
                        ? null
                        : () => _executarImportacao(isVeiculo: true),
                    icon: _processando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.local_shipping),
                    label: Text(
                      _processando ? 'Processando...' : 'Importar Veículos (.csv)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: _processando
                        ? null
                        : () => _executarImportacao(isVeiculo: false),
                    icon: _processando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.badge),
                    label: Text(
                      _processando ? 'Processando...' : 'Importar Motoristas (.csv)',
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
                    'Backup Local (JSON)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Gera um arquivo completo com veículos, motoristas, vínculos e tributos para salvar no drive ou compartilhar.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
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
                      _processando ? 'Processando...' : 'Exportar Backup Completo',
                    ),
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
                      'Resultado da Importação',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Importados: ${res.importados}'),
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
