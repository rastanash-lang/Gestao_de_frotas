import 'package:flutter/material.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/database/database_helper.dart';
import '../../../data/models/alerta_item_model.dart';
import '../../../data/models/tributo_model.dart';
import '../../../data/repositories/dashboard_repository.dart';
import '../../../data/repositories/tributo_repository.dart';
import '../../widgets/semaforo_badge.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onAtualizarTudo;

  const DashboardScreen({super.key, this.onAtualizarTudo});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dashboardRepo = DashboardRepository();
  final _tributoRepo = TributoRepository();

  ResumoDashboard? _resumo;
  NivelUrgencia? _filtroUrgencia;
  CategoriaAlerta? _filtroCategoria;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final dados = await _dashboardRepo.carregarResumo();
      await NotificationService.instance.sincronizarAlertas(dados.alertas);

      if (!mounted) return;
      setState(() {
        _resumo = dados;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar dashboard: $e')),
      );
    }
  }

  Future<void> _marcarParcelaTributoComoPaga(AlertaItemModel alerta) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery('''
      SELECT
        tp.*,
        t.tipo_tributo,
        t.ano_exercicio,
        v.placa AS placa_veiculo,
        v.modelo AS modelo_veiculo
      FROM tributo_parcelas tp
      INNER JOIN tributos t ON t.id = tp.tributo_id
      INNER JOIN veiculos v ON v.id = t.veiculo_id
      WHERE tp.tributo_id = ? AND tp.status != 'Pago'
      ORDER BY tp.data_vencimento ASC, tp.numero_parcela ASC
      LIMIT 1
    ''', [alerta.referenciaId]);

    if (!mounted) return;

    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não há parcelas pendentes para este tributo.'),
        ),
      );
      return;
    }

    final parcela = TributoParcelaModel.fromMap(rows.first);
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar pagamento'),
        content: Text(
          'Marcar Parcela ${parcela.numeroParcela} (${CurrencyHelper.formatar(parcela.valorParcela)}) de ${alerta.titulo} como PAGA?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar pago'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await _tributoRepo.alternarPagamentoParcela(parcela);
    widget.onAtualizarTudo?.call();
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Parcela marcada como paga!')),
    );
  }

  Future<void> _atualizarDataAlerta(AlertaItemModel alerta) async {
    final dataInicial =
        DateTime.tryParse(alerta.dataVencimento) ?? DateTime.now();
    final novaData = await showDatePicker(
      context: context,
      initialDate: dataInicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );

    if (novaData == null) return;

    final novaDataIso = DateHelper.dateToIso(novaData);
    final now = DateHelper.nowIsoTimestamp();
    final db = await DatabaseHelper.instance.database;

    switch (alerta.categoria) {
      case CategoriaAlerta.cnh:
        await db.update(
          'motoristas',
          {
            'validade_cnh': novaDataIso,
            'updated_at': now,
            'sync_status': 0,
          },
          where: 'id = ?',
          whereArgs: [alerta.referenciaId],
        );
        break;
      case CategoriaAlerta.toxicologico:
        await db.update(
          'motoristas',
          {
            'validade_toxicologico': novaDataIso,
            'updated_at': now,
            'sync_status': 0,
          },
          where: 'id = ?',
          whereArgs: [alerta.referenciaId],
        );
        break;
      case CategoriaAlerta.vistoria:
        await db.update(
          'veiculos',
          {
            'data_vistoria': novaDataIso,
            'updated_at': now,
            'sync_status': 0,
          },
          where: 'id = ?',
          whereArgs: [alerta.referenciaId],
        );
        break;
      case CategoriaAlerta.tacografo:
        await db.update(
          'veiculos',
          {
            'validade_tacografo': novaDataIso,
            'updated_at': now,
            'sync_status': 0,
          },
          where: 'id = ?',
          whereArgs: [alerta.referenciaId],
        );
        break;
      case CategoriaAlerta.tributo:
        return;
    }

    widget.onAtualizarTudo?.call();
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Validade atualizada para ${DateHelper.isoParaBr(novaDataIso)}.',
        ),
      ),
    );
  }

  Future<void> _abrirDetalhesAlerta(AlertaItemModel alerta) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 680),
      builder: (ctx) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom +
            MediaQuery.viewPaddingOf(ctx).bottom;
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          AppTheme.corFundoUrgencia(alerta.urgencia),
                      child: Icon(
                        _iconeCategoria(alerta.categoria),
                        color: AppTheme.corTextoUrgencia(alerta.urgencia),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        alerta.titulo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  alerta.subtitulo,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
                SemaforoBadge(dataIso: alerta.dataVencimento),
                const SizedBox(height: 20),
                if (alerta.categoria == CategoriaAlerta.tributo)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _marcarParcelaTributoComoPaga(alerta);
                      },
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Marcar parcela como paga'),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _atualizarDataAlerta(alerta);
                      },
                      icon: const Icon(Icons.edit_calendar),
                      label: const Text('Atualizar validade / status'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _iconeCategoria(CategoriaAlerta cat) {
    switch (cat) {
      case CategoriaAlerta.cnh:
        return Icons.badge;
      case CategoriaAlerta.toxicologico:
        return Icons.science;
      case CategoriaAlerta.tacografo:
        return Icons.speed;
      case CategoriaAlerta.vistoria:
        return Icons.fact_check;
      case CategoriaAlerta.tributo:
        return Icons.receipt_long;
    }
  }

  Widget _buildSemaforoCard({
    required String titulo,
    required int quantidade,
    required NivelUrgencia nivel,
    required IconData icone,
  }) {
    final selecionado = _filtroUrgencia == nivel;
    final cor = AppTheme.corTextoUrgencia(nivel);
    final fundo = AppTheme.corFundoUrgencia(nivel);

    return Expanded(
      child: Card(
        color: selecionado ? fundo : Colors.white,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() {
              _filtroUrgencia = selecionado ? null : nivel;
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icone, color: cor, size: 20),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        quantidade.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: cor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChipCategoria({
    required String label,
    required IconData icone,
    required CategoriaAlerta? categoria,
    required int quantidade,
  }) {
    final selecionado = _filtroCategoria == categoria;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: Icon(icone, size: 17),
        label: Text('$label ($quantidade)'),
        selected: selecionado,
        onSelected: (_) {
          setState(() {
            _filtroCategoria = selecionado ? null : categoria;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando || _resumo == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final r = _resumo!;

    // Base filtrada pela urgência (semáforo), para exibir contagens corretas nas categorias
    final basePorUrgencia = _filtroUrgencia == null
        ? r.alertas
        : r.alertas.where((a) => a.urgencia == _filtroUrgencia).toList();

    final alertasFiltrados = _filtroCategoria == null
        ? basePorUrgencia
        : basePorUrgencia
            .where((a) => a.categoria == _filtroCategoria)
            .toList();

    final qtdTacografo = basePorUrgencia
        .where((a) => a.categoria == CategoriaAlerta.tacografo)
        .length;
    final qtdVistoria = basePorUrgencia
        .where((a) => a.categoria == CategoriaAlerta.vistoria)
        .length;
    final qtdToxicologico = basePorUrgencia
        .where((a) => a.categoria == CategoriaAlerta.toxicologico)
        .length;
    final qtdCnh =
        basePorUrgencia.where((a) => a.categoria == CategoriaAlerta.cnh).length;
    final qtdTributo = basePorUrgencia
        .where((a) => a.categoria == CategoriaAlerta.tributo)
        .length;

    final temAlgumFiltro =
        _filtroUrgencia != null || _filtroCategoria != null;

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          Row(
            children: [
              _buildSemaforoCard(
                titulo: 'Crítico (<=7d)',
                quantidade: r.criticosVermelho,
                nivel: NivelUrgencia.vermelho,
                icone: Icons.error_outline,
              ),
              const SizedBox(width: 8),
              _buildSemaforoCard(
                titulo: 'Atenção (30d)',
                quantidade: r.atencaoAmarelo,
                nivel: NivelUrgencia.amarelo,
                icone: Icons.warning_amber_rounded,
              ),
              const SizedBox(width: 8),
              _buildSemaforoCard(
                titulo: 'Em Dia (>30d)',
                quantidade: r.dentroPrazoVerde,
                nivel: NivelUrgencia.verde,
                icone: Icons.check_circle_outline,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resumo Financeiro e Frota',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${r.totalVeiculos} veículos • ${r.totalMotoristas} motoristas',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pago',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              CurrencyHelper.formatar(r.financeiro.totalPago),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.semaforoVerde,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A Pagar',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              CurrencyHelper.formatar(r.financeiro.totalAPagar),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.semaforoAmarelo,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vencido',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              CurrencyHelper.formatar(r.financeiro.totalVencido),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.semaforoVermelho,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                _buildChipCategoria(
                  label: 'Todos',
                  icone: Icons.list_alt,
                  categoria: null,
                  quantidade: basePorUrgencia.length,
                ),
                _buildChipCategoria(
                  label: 'Tacógrafo',
                  icone: Icons.speed,
                  categoria: CategoriaAlerta.tacografo,
                  quantidade: qtdTacografo,
                ),
                _buildChipCategoria(
                  label: 'Vistoria',
                  icone: Icons.fact_check,
                  categoria: CategoriaAlerta.vistoria,
                  quantidade: qtdVistoria,
                ),
                _buildChipCategoria(
                  label: 'Toxicológico',
                  icone: Icons.science,
                  categoria: CategoriaAlerta.toxicologico,
                  quantidade: qtdToxicologico,
                ),
                _buildChipCategoria(
                  label: 'CNH',
                  icone: Icons.badge,
                  categoria: CategoriaAlerta.cnh,
                  quantidade: qtdCnh,
                ),
                _buildChipCategoria(
                  label: 'Tributos',
                  icone: Icons.receipt_long,
                  categoria: CategoriaAlerta.tributo,
                  quantidade: qtdTributo,
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  !temAlgumFiltro
                      ? 'Próximos Vencimentos (${alertasFiltrados.length})'
                      : 'Alertas Filtrados (${alertasFiltrados.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (temAlgumFiltro)
                TextButton(
                  onPressed: () => setState(() {
                    _filtroUrgencia = null;
                    _filtroCategoria = null;
                  }),
                  child: const Text('Limpar filtros'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (alertasFiltrados.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('Nenhum vencimento pendente nesta categoria.'),
                ),
              ),
            )
          else
            ...alertasFiltrados.map(
              (a) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _abrirDetalhesAlerta(a),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: AppTheme.corFundoUrgencia(a.urgencia),
                          child: Icon(
                            _iconeCategoria(a.categoria),
                            color: AppTheme.corTextoUrgencia(a.urgencia),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.titulo,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                a.subtitulo,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SemaforoBadge(dataIso: a.dataVencimento),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
