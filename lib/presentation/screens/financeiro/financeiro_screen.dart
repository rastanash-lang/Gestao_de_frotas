import 'package:flutter/material.dart';
import '../../../core/services/relatorio_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/models/tributo_model.dart';
import '../../../data/repositories/tributo_repository.dart';
import '../../widgets/semaforo_badge.dart';
import 'tributo_form_screen.dart';

class FinanceiroScreen extends StatefulWidget {
  const FinanceiroScreen({super.key});

  @override
  State<FinanceiroScreen> createState() => _FinanceiroScreenState();
}

class _FinanceiroScreenState extends State<FinanceiroScreen> {
  final _tributoRepo = TributoRepository();
  final _relatorioService = RelatorioService();
  final _buscaController = TextEditingController();
  final _anoRelatorioController = TextEditingController();

  List<TributoParcelaModel> _parcelas = [];
  ResumoFinanceiro _resumo = const ResumoFinanceiro(
    totalPago: 0,
    totalAPagar: 0,
    totalVencido: 0,
  );
  String _filtroStatus = 'Todos';
  String _filtroTipo = 'Todos';
  bool _carregando = true;
  bool _processandoRelatorio = false;
  RelatorioConsolidado? _relatorioAtual;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _anoRelatorioController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final resumo = await _tributoRepo.obterResumo();
      final lista = await _tributoRepo.listarParcelas(
        filtroStatus: _filtroStatus,
        tipoTributo: _filtroTipo,
        buscaPlacaOuModelo: _buscaController.text,
      );

      if (!mounted) return;
      setState(() {
        _resumo = resumo;
        _parcelas = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar financeiro: $e')),
      );
    }
  }

  Future<void> _abrirNovoLancamento() async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TributoFormScreen()),
    );
    if (salvou == true) {
      await _carregar();
    }
  }

  Future<void> _togglePagamento(TributoParcelaModel parcela) async {
    final marcandoComoPago = !parcela.isPago;
    final descricaoItem =
        '${parcela.tipoTributo ?? 'Tributo'} • Parcela ${parcela.numeroParcela}'
        '${parcela.placaVeiculo != null ? ' (${parcela.placaVeiculo})' : ''}'
        ' (${CurrencyHelper.formatar(parcela.valorParcela)})';

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          marcandoComoPago
              ? 'Confirmar pagamento'
              : 'Desfazer pagamento',
        ),
        content: Text(
          marcandoComoPago
              ? 'Deseja marcar $descricaoItem como PAGO?'
              : 'Deseja marcar $descricaoItem novamente como PENDENTE/ATRASADO?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(marcandoComoPago ? 'Confirmar pago' : 'Desfazer pago'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await _tributoRepo.alternarPagamentoParcela(parcela);
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          marcandoComoPago
              ? 'Parcela marcada como paga!'
              : 'Parcela atualizada para pendente.',
        ),
      ),
    );
  }

  Future<void> _excluirTributo(TributoParcelaModel parcela) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir lançamento'),
        content: Text(
          'Deseja excluir todo o lançamento de ${parcela.tipoTributo ?? 'tributo'} (${parcela.anoExercicio ?? ''}) do veículo ${parcela.placaVeiculo ?? ''}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await _tributoRepo.excluirTributo(parcela.tributoId);
    await _carregar();
  }

  int? _lerAnoRelatorio() {
    final txt = _anoRelatorioController.text.trim();
    if (txt.isEmpty) return null;
    final ano = int.tryParse(txt);
    if (ano == null || ano < 1900 || ano > 2100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um ano válido (ex.: 2026).')),
      );
      return -1;
    }
    return ano;
  }

  Future<void> _gerarRelatorio(TipoRelatorioFrota tipo) async {
    final ano = _lerAnoRelatorio();
    if (ano == -1) return;

    setState(() => _processandoRelatorio = true);
    try {
      final rel = await _relatorioService.gerarRelatorio(
        tipo: tipo,
        anoExercicio: ano,
      );
      if (!mounted) return;
      setState(() {
        _relatorioAtual = rel;
        _processandoRelatorio = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _processandoRelatorio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao gerar relatório: $e')),
      );
    }
  }

  Future<void> _exportarPdf() async {
    final rel = _relatorioAtual;
    if (rel == null) return;
    setState(() => _processandoRelatorio = true);
    try {
      await _relatorioService.exportarRelatorioPdf(rel);
      if (!mounted) return;
      setState(() => _processandoRelatorio = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _processandoRelatorio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao exportar PDF: $e')),
      );
    }
  }

  Future<void> _enviarCanal(String canal) async {
    final rel = _relatorioAtual;
    if (rel == null) return;
    setState(() => _processandoRelatorio = true);
    try {
      await _relatorioService.enviarRelatorioPorCanal(
        rel,
        canal: canal,
        incluirPdf: true,
      );
      if (!mounted) return;
      setState(() => _processandoRelatorio = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _processandoRelatorio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao enviar por $canal: $e')),
      );
    }
  }

  Widget _buildResumoCard(
    String titulo,
    double valor,
    Color cor,
    IconData icone,
  ) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icone, size: 18, color: cor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      titulo,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                CurrencyHelper.formatar(valor),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: cor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecaoRelatorios() {
    final rel = _relatorioAtual;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Relatórios',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Gere relatórios financeiros ou de IPVA (separados por motorista), exporte em PDF ou envie por WhatsApp e E-mail.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 170,
              child: TextField(
                controller: _anoRelatorioController,
                keyboardType: TextInputType.number,
                enabled: !_processandoRelatorio,
                decoration: const InputDecoration(
                  labelText: 'Ano (opcional)',
                  hintText: 'Ex.: 2026',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _processandoRelatorio
                      ? null
                      : () => _gerarRelatorio(TipoRelatorioFrota.financeiroGeral),
                  icon: const Icon(Icons.account_balance_wallet),
                  label: const Text('Relatório Financeiro'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _processandoRelatorio
                      ? null
                      : () => _gerarRelatorio(TipoRelatorioFrota.ipva),
                  icon: const Icon(Icons.directions_car),
                  label: const Text('Relatório de IPVA'),
                ),
              ],
            ),
            if (rel != null) ...[
              const Divider(height: 20),
              Text(
                rel.titulo,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Total: ${CurrencyHelper.formatar(rel.totalGeral)} • '
                'Pago: ${CurrencyHelper.formatar(rel.totalPago)} • '
                'A Pagar: ${CurrencyHelper.formatar(rel.totalAPagar)} • '
                'Vencido: ${CurrencyHelper.formatar(rel.totalVencido)}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _processandoRelatorio ? null : _exportarPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Exportar PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _processandoRelatorio
                        ? null
                        : () => _enviarCanal('WhatsApp'),
                    icon: const Icon(Icons.chat),
                    label: const Text('Enviar WhatsApp'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _processandoRelatorio
                        ? null
                        : () => _enviarCanal('E-mail'),
                    icon: const Icon(Icons.email_outlined),
                    label: const Text('Enviar E-mail'),
                  ),
                ],
              ),
              if (rel.tipo == TipoRelatorioFrota.ipva &&
                  rel.gruposPorMotorista.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'IPVA por Motorista:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                ...rel.gruposPorMotorista.map(
                  (g) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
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
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirNovoLancamento,
        icon: const Icon(Icons.add),
        label: const Text('Novo Tributo'),
      ),
      body: RefreshIndicator(
        onRefresh: _carregar,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 84),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  _buildResumoCard(
                    'Pago',
                    _resumo.totalPago,
                    AppTheme.semaforoVerde,
                    Icons.check_circle,
                  ),
                  const SizedBox(width: 6),
                  _buildResumoCard(
                    'A Pagar',
                    _resumo.totalAPagar,
                    AppTheme.semaforoAmarelo,
                    Icons.schedule,
                  ),
                  const SizedBox(width: 6),
                  _buildResumoCard(
                    'Vencido',
                    _resumo.totalVencido,
                    AppTheme.semaforoVermelho,
                    Icons.warning,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: TextField(
                controller: _buscaController,
                decoration: InputDecoration(
                  hintText: 'Filtrar por placa ou modelo...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _buscaController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _buscaController.clear();
                            _carregar();
                          },
                        )
                      : null,
                ),
                onChanged: (_) => _carregar(),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  ...['Todos', 'Pendente', 'Atrasado', 'Pago'].map((s) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: _filtroStatus == s,
                        onSelected: (_) {
                          setState(() => _filtroStatus = s);
                          _carregar();
                        },
                      ),
                    );
                  }),
                  const SizedBox(width: 6),
                  ...['Todos', 'IPVA', 'Licenciamento'].map((t) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(t),
                        selected: _filtroTipo == t,
                        onSelected: (_) {
                          setState(() => _filtroTipo = t);
                          _carregar();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            if (_carregando)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_parcelas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text('Nenhuma parcela encontrada para o filtro.'),
                    ),
                  ),
                ),
              )
            else
              ..._parcelas.map((p) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  child: Card(
                    child: ListTile(
                      title: Text(
                        '${p.placaVeiculo ?? '-'} • ${p.tipoTributo ?? 'Tributo'} (${p.anoExercicio ?? ''})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Parcela ${p.numeroParcela} • ${CurrencyHelper.formatar(p.valorParcela)} • Venc: ${DateHelper.isoParaBr(p.dataVencimento)}',
                          ),
                          const SizedBox(height: 6),
                          SemaforoBadge(
                            dataIso: p.dataVencimento,
                            rotuloCustomizado: p.status,
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: p.isPago
                                ? 'Desfazer pagamento'
                                : 'Marcar como pago',
                            icon: Icon(
                              p.isPago
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: p.isPago
                                  ? AppTheme.semaforoVerde
                                  : Colors.grey.shade600,
                            ),
                            onPressed: () => _togglePagamento(p),
                          ),
                          IconButton(
                            tooltip: 'Excluir lançamento',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _excluirTributo(p),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _buildSecaoRelatorios(),
            ),
          ],
        ),
      ),
    );
  }
}
