import 'package:flutter/material.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../data/models/alerta_item_model.dart';
import '../../../data/repositories/dashboard_repository.dart';
import '../../widgets/semaforo_badge.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onAtualizarTudo;

  const DashboardScreen({super.key, this.onAtualizarTudo});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dashboardRepo = DashboardRepository();

  ResumoDashboard? _resumo;
  NivelUrgencia? _filtroUrgencia;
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

  @override
  Widget build(BuildContext context) {
    if (_carregando || _resumo == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final r = _resumo!;
    final alertasFiltrados = _filtroUrgencia == null
        ? r.alertas
        : r.alertas.where((a) => a.urgencia == _filtroUrgencia).toList();

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: const EdgeInsets.all(12),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _filtroUrgencia == null
                      ? 'Próximos Vencimentos (${alertasFiltrados.length})'
                      : 'Alertas Filtrados (${alertasFiltrados.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_filtroUrgencia != null)
                TextButton(
                  onPressed: () => setState(() => _filtroUrgencia = null),
                  child: const Text('Limpar filtro'),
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
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
