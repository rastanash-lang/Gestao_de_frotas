import 'package:flutter/material.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/models/veiculo_model.dart';
import '../../../data/repositories/veiculo_repository.dart';
import '../../widgets/semaforo_badge.dart';
import 'veiculo_detail_screen.dart';
import 'veiculo_form_screen.dart';

class VeiculosScreen extends StatefulWidget {
  const VeiculosScreen({super.key});

  @override
  State<VeiculosScreen> createState() => _VeiculosScreenState();
}

class _VeiculosScreenState extends State<VeiculosScreen> {
  final _veiculoRepo = VeiculoRepository();
  final _buscaController = TextEditingController();

  List<VeiculoModel> _veiculos = [];
  VeiculoModel? _selecionado;
  String _filtroStatus = 'Todos';
  bool _carregando = true;

  static const List<String> _filtros = [
    'Todos',
    'Ativo',
    'Em Manutenção',
    'Inativo',
  ];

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
      final lista = await _veiculoRepo.listarTodos(
        busca: _buscaController.text,
        statusFiltro: _filtroStatus,
      );
      VeiculoModel? atual = _selecionado;
      if (atual != null) {
        atual = lista.where((v) => v.id == atual!.id).firstOrNull;
      }
      atual ??= lista.firstOrNull;

      if (!mounted) return;
      setState(() {
        _veiculos = lista;
        _selecionado = atual;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar veículos: $e')),
      );
    }
  }

  Future<void> _abrirFormulario({VeiculoModel? veiculo}) async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => VeiculoFormScreen(veiculo: veiculo)),
    );
    if (salvou == true) {
      await _carregar();
    }
  }

  Future<void> _abrirDetalhes(VeiculoModel veiculo) async {
    final alterou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => VeiculoDetailScreen(veiculoId: veiculo.id)),
    );
    if (alterou == true) {
      await _carregar();
    }
  }

  Future<void> _excluir(VeiculoModel veiculo) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir veículo'),
        content: Text('Deseja excluir o veículo ${veiculo.placa} (${veiculo.modelo})?'),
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

    await _veiculoRepo.excluir(veiculo.id);
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Veículo excluído.')),
    );
  }

  Widget _buildCardVeiculo(VeiculoModel v, {bool isTablet = false}) {
    final selecionado = isTablet && _selecionado?.id == v.id;

    return Card(
      color: selecionado
          ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35)
          : Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (isTablet) {
            setState(() => _selecionado = v);
          } else {
            _abrirDetalhes(v);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${v.placa} • ${v.modelo}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Chip(
                    label: Text(v.status),
                    visualDensity: VisualDensity.compact,
                  ),
                  PopupMenuButton<String>(
                    onSelected: (acao) {
                      if (acao == 'detalhes') _abrirDetalhes(v);
                      if (acao == 'editar') _abrirFormulario(veiculo: v);
                      if (acao == 'excluir') _excluir(v);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'detalhes', child: Text('Vínculos e Detalhes')),
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
                      PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                    ],
                  ),
                ],
              ),
              Text(
                '${v.tipo} • Ano ${v.ano}',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SemaforoBadge(
                    dataIso: v.dataVistoria,
                    rotuloCustomizado:
                        'Vistoria: ${DateHelper.isoParaBr(v.dataVistoria)} (${DateHelper.textoPrazo(v.dataVistoria)})',
                  ),
                  if (v.validadeTacografo != null)
                    SemaforoBadge(
                      dataIso: v.validadeTacografo!,
                      rotuloCustomizado:
                          'Tacógrafo: ${DateHelper.isoParaBr(v.validadeTacografo)} (${DateHelper.textoPrazo(v.validadeTacografo!)})',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _buscaController,
              decoration: InputDecoration(
                hintText: 'Buscar por placa ou modelo...',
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
              children: _filtros.map((status) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(status),
                    selected: _filtroStatus == status,
                    onSelected: (_) {
                      setState(() => _filtroStatus = status);
                      _carregar();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _veiculos.isEmpty
                    ? const Center(child: Text('Nenhum veículo cadastrado.'))
                    : isTablet
                        ? Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _veiculos.length,
                                  itemBuilder: (_, i) => _buildCardVeiculo(
                                    _veiculos[i],
                                    isTablet: true,
                                  ),
                                ),
                              ),
                              const VerticalDivider(width: 1),
                              Expanded(
                                flex: 5,
                                child: _selecionado != null
                                    ? Center(
                                        child: FilledButton.icon(
                                          onPressed: () => _abrirDetalhes(_selecionado!),
                                          icon: const Icon(Icons.manage_accounts),
                                          label: Text(
                                            'Gerenciar Vínculos de ${_selecionado!.placa}',
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _veiculos.length,
                            itemBuilder: (_, i) => _buildCardVeiculo(_veiculos[i]),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Veículo'),
      ),
    );
  }
}

extension _FirstOrNullExt<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
