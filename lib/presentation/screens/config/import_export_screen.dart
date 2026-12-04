import 'package:flutter/material.dart';
import '../../../core/services/csv_backup_service.dart';
import '../../../core/services/relatorio_service.dart';
import '../../../core/utils/currency_helper.dart';

class ImportExportScreen extends StatefulWidget {
  const ImportExportScreen({super.key});

  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  final _service = CsvBackupService();
  final _relatorioService = RelatorioService();
  final _anoController = TextEditingController();

  bool _processando = false;
  ImportDuplicatePolicy _politicaDuplicados =
      ImportDuplicatePolicy.ignoreDuplicates;
  ResultadoImportacaoCsv? _ultimoResultado;
  RelatorioConsolidado? _ultimoRelatorio;

  @override
  void dispose() {
    _anoController.dispose();
    super.dispose();
  }

  int? _lerAnoFiltro() {
    final texto = _anoController.text.trim();
    if (texto.isEmpty) return null;
    final parsed = int.tryParse(texto);
    if (parsed == null || parsed < 1900 || parsed > 2100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um ano válido (ex.: 2026).')),
      );
      return -1;
    }
    return parsed;
  }

  Future<void> _gerarRelatorio(TipoRelatorioFrota tipo) async {
    final ano = _lerAnoFiltro();
    if (ano == -1) return;

    setState(() => _processando = true);
    try {
      final rel = await _relatorioService.gerarRelatorio(
        tipo: tipo,
        anoExercicio: ano,
      );
      if (!mounted) return;
      setState(() {
        _ultimoRelatorio = rel;
        _processando = false;
      });
    } catch (e, st) {
      debugPrint('Erro ao gerar relatório: $e\n$st');
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao gerar relatório: $e')),
      );
    }
  }

  Future<void> _exportarRelatorioCsv() async {
    final rel = _ultimoRelatorio;
    if (rel == null) return;

    setState(() => _processando = true);
    try {
      await _relatorioService.exportarRelatorioCsv(rel);
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${rel.titulo} exportado em CSV.')),
      );
    } catch (e, st) {
      debugPrint('Erro ao exportar relatório CSV: $e\n$st');
      if (!mounted) return;
      setState(() => _processando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao exportar CSV: $e')),
      );
    }
  }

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
    final rel = _ultimoRelatorio;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Importação e Backup'),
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
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Relatórios',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Gere relatórios financeiros consolidados ou de IPVA (separados por motorista) e exporte em CSV.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 170,
                    child: TextField(
                      controller: _anoController,
                      keyboardType: TextInputType.number,
                      enabled: !_processando,
                      decoration: const InputDecoration(
                        labelText: 'Ano (opcional)',
                        hintText: 'Ex.: 2026',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: _processando
                            ? null
                            : () => _gerarRelatorio(
                                  TipoRelatorioFrota.financeiroGeral,
                                ),
                        icon: const Icon(Icons.account_balance_wallet),
                        label: const Text('Relatório Financeiro'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _processando
                            ? null
                            : () => _gerarRelatorio(TipoRelatorioFrota.ipva),
                        icon: const Icon(Icons.directions_car),
                        label: const Text('Relatório de IPVA'),
                      ),
                    ],
                  ),
                  if (rel != null) ...[
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            rel.titulo,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _processando ? null : _exportarRelatorioCsv,
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('CSV'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total: ${CurrencyHelper.formatar(rel.totalGeral)} • '
                      'Pago: ${CurrencyHelper.formatar(rel.totalPago)} • '
                      'A Pagar: ${CurrencyHelper.formatar(rel.totalAPagar)} • '
                      'Vencido: ${CurrencyHelper.formatar(rel.totalVencido)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (rel.tipo == TipoRelatorioFrota.ipva &&
                        rel.gruposPorMotorista.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'IPVA por Motorista:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...rel.gruposPorMotorista.map(
                        (g) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${g.motoristaNome} (${g.quantidadeVeiculosOuIpvas})',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Total: ${CurrencyHelper.formatar(g.totalGeral)} • '
                                  'Pago: ${CurrencyHelper.formatar(g.totalPago)} • '
                                  'A Pagar: ${CurrencyHelper.formatar(g.totalAPagar)} • '
                                  'Vencido: ${CurrencyHelper.formatar(g.totalVencido)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  g.itens
                                      .map(
                                        (it) =>
                                            '${it.placa} (${it.anoExercicio})',
                                      )
                                      .join(', '),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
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
