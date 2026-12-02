import 'package:flutter/material.dart';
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
    await _tributoRepo.alternarPagamentoParcela(parcela);
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          parcela.isPago
              ? 'Parcela marcada como pendente.'
              : 'Parcela paga com sucesso!',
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
      body: Column(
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
                _buildResumoCard(
                  'A Pagar',
                  _resumo.totalAPagar,
                  AppTheme.semaforoAmarelo,
                  Icons.schedule,
                ),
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
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _parcelas.isEmpty
                    ? const Center(child: Text('Nenhuma parcela encontrada.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _parcelas.length,
                        itemBuilder: (_, index) {
                          final p = _parcelas[index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${p.placaVeiculo ?? '-'} • ${p.tipoTributo ?? ''} ${p.anoExercicio ?? ''}',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        CurrencyHelper.formatar(p.valorParcela),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (acao) {
                                          if (acao == 'excluir') _excluirTributo(p);
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'excluir',
                                            child: Text('Excluir lançamento'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${p.modeloVeiculo ?? ''} • Parcela ${p.numeroParcela} • Venc.: ${DateHelper.isoParaBr(p.dataVencimento)}',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      SemaforoBadge(
                                        dataIso: p.dataVencimento,
                                        pago: p.isPago,
                                      ),
                                      TextButton.icon(
                                        onPressed: () => _togglePagamento(p),
                                        icon: Icon(
                                          p.isPago
                                              ? Icons.undo
                                              : Icons.check_circle_outline,
                                        ),
                                        label: Text(
                                          p.isPago ? 'Desfazer pago' : 'Marcar pago',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirNovoLancamento,
        icon: const Icon(Icons.add),
        label: const Text('Lançar Tributo'),
      ),
    );
  }
}
