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

  List<TributoParcelaModel> _parcelas = [];
  ResumoFinanceiro _resumo = const ResumoFinanceiro(
    totalPago: 0,
    totalAPagar: 0,
    totalVencido: 0,
  );
  String _filtroStatus = 'Todos';
  String _filtroTipo = 'Todos';
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _buscaController.dispose();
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
          marcandoComoPago ? 'Confirmar pagamento' : 'Desfazer pagamento',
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

  Future<void> _abrirModalRelatorios() async {
    final anoController = TextEditingController();
    RelatorioConsolidado? relatorio;
    bool processando = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            int? lerAno() {
              final txt = anoController.text.trim();
              if (txt.isEmpty) return null;
              final ano = int.tryParse(txt);
              if (ano == null || ano < 1900 || ano > 2100) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Informe um ano válido (ex.: 2026).'),
                  ),
                );
                return -1;
              }
              return ano;
            }

            Future<void> gerar(TipoRelatorioFrota tipo) async {
              final ano = lerAno();
              if (ano == -1) return;
              setSheetState(() => processando = true);
              try {
                final res = await _relatorioService.gerarRelatorio(
                  tipo: tipo,
                  anoExercicio: ano,
                );
                if (!ctx.mounted) return;
                setSheetState(() {
                  relatorio = res;
                  processando = false;
                });
              } catch (e) {
                if (!ctx.mounted) return;
                setSheetState(() => processando = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erro ao gerar relatório: $e')),
                );
              }
            }

            final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom;

            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Relatórios Financeiros',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: anoController,
                      keyboardType: TextInputType.number,
                      enabled: !processando,
                      decoration: const InputDecoration(
                        labelText: 'Ano de exercício (opcional)',
                        hintText: 'Ex.: 2026',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: processando
                              ? null
                              : () => gerar(TipoRelatorioFrota.financeiroGeral),
                          icon: const Icon(Icons.account_balance_wallet),
                          label: const Text('Relatório Financeiro'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: processando
                              ? null
                              : () => gerar(TipoRelatorioFrota.ipva),
                          icon: const Icon(Icons.directions_car),
                          label: const Text('Relatório de IPVA'),
                        ),
                      ],
                    ),
                    if (relatorio != null) ...[
                      const Divider(height: 24),
                      Text(
                        relatorio!.titulo,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Total: ${CurrencyHelper.formatar(relatorio!.totalGeral)} • '
                        'Pago: ${CurrencyHelper.formatar(relatorio!.totalPago)} • '
                        'A Pagar: ${CurrencyHelper.formatar(relatorio!.totalAPagar)} • '
                        'Vencido: ${CurrencyHelper.formatar(relatorio!.totalVencido)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: processando
                                ? null
                                : () async {
                                    setSheetState(() => processando = true);
                                    try {
                                      await _relatorioService
                                          .exportarRelatorioPdf(relatorio!);
                                    } finally {
                                      if (ctx.mounted) {
                                        setSheetState(() => processando = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.picture_as_pdf),
                            label: const Text('Exportar PDF'),
                          ),
                          OutlinedButton.icon(
                            onPressed: processando
                                ? null
                                : () async {
                                    setSheetState(() => processando = true);
                                    try {
                                      await _relatorioService
                                          .enviarRelatorioPorCanal(
                                        relatorio!,
                                        canal: 'WhatsApp',
                                        incluirPdf: true,
                                      );
                                    } finally {
                                      if (ctx.mounted) {
                                        setSheetState(() => processando = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.chat),
                            label: const Text('WhatsApp'),
                          ),
                          OutlinedButton.icon(
                            onPressed: processando
                                ? null
                                : () async {
                                    setSheetState(() => processando = true);
                                    try {
                                      await _relatorioService
                                          .enviarRelatorioPorCanal(
                                        relatorio!,
                                        canal: 'E-mail',
                                        incluirPdf: true,
                                      );
                                    } finally {
                                      if (ctx.mounted) {
                                        setSheetState(() => processando = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.email_outlined),
                            label: const Text('E-mail'),
                          ),
                        ],
                      ),
                      if (relatorio!.tipo == TipoRelatorioFrota.ipva &&
                          relatorio!.gruposPorMotorista.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'IPVA por Motorista:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...relatorio!.gruposPorMotorista.map(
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
          },
        );
      },
    );

    anoController.dispose();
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
                  const SizedBox(width: 4),
                  ActionChip(
                    avatar: const Icon(Icons.summarize, size: 18),
                    label: const Text('Relatórios'),
                    onPressed: _abrirModalRelatorios,
                  ),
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
          ],
        ),
      ),
    );
  }
}
