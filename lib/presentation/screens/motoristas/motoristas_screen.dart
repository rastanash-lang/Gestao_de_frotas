import 'package:flutter/material.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/motorista_model.dart';
import '../../../data/models/vinculo_model.dart';
import '../../../data/repositories/motorista_repository.dart';
import '../../../data/repositories/vinculo_repository.dart';
import '../../widgets/semaforo_badge.dart';
import 'motorista_form_screen.dart';

class MotoristasScreen extends StatefulWidget {
  const MotoristasScreen({super.key});

  @override
  State<MotoristasScreen> createState() => _MotoristasScreenState();
}

class _MotoristasScreenState extends State<MotoristasScreen> {
  final _motoristaRepo = MotoristaRepository();
  final _vinculoRepo = VinculoRepository();
  final _buscaController = TextEditingController();

  List<MotoristaModel> _motoristas = [];
  MotoristaModel? _selecionado;
  List<VinculoModel> _historicoSelecionado = [];
  String _filtroStatus = 'Todos';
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
      final lista = await _motoristaRepo.listarTodos(
        busca: _buscaController.text,
        statusFiltro: _filtroStatus,
      );
      MotoristaModel? atual = _selecionado;
      if (atual != null) {
        atual = lista.where((m) => m.id == atual!.id).firstOrNull;
      }
      atual ??= lista.firstOrNull;

      List<VinculoModel> hist = [];
      if (atual != null) {
        hist = await _vinculoRepo.listarHistoricoDoMotorista(atual.id);
      }

      if (!mounted) return;
      setState(() {
        _motoristas = lista;
        _selecionado = atual;
        _historicoSelecionado = hist;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar motoristas: $e')),
      );
    }
  }

  Future<void> _abrirFormulario({MotoristaModel? motorista}) async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MotoristaFormScreen(motorista: motorista),
      ),
    );
    if (salvou == true) {
      await _carregar();
    }
  }

  Future<void> _excluir(MotoristaModel motorista) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir motorista'),
        content: Text('Deseja remover "${motorista.nome}"?'),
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

    try {
      await _motoristaRepo.excluir(motorista.id);
      await _carregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Motorista removido.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Widget _buildCardMotorista(MotoristaModel m, {bool selecionado = false}) {
    return Card(
      color: selecionado ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35) : Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final hist = await _vinculoRepo.listarHistoricoDoMotorista(m.id);
          if (!mounted) return;
          setState(() {
            _selecionado = m;
            _historicoSelecionado = hist;
          });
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
                      m.nome,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Chip(
                    label: Text('${m.status} • CNH ${m.categoriaCnh}'),
                    visualDensity: VisualDensity.compact,
                  ),
                  PopupMenuButton<String>(
                    onSelected: (acao) {
                      if (acao == 'editar') _abrirFormulario(motorista: m);
                      if (acao == 'excluir') _excluir(m);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
                      PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                    ],
                  ),
                ],
              ),
              Text(
                'CPF: ${Validators.formatarCpf(m.cpf)} • Tel: ${m.telefone}',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SemaforoBadge(
                    dataIso: m.validadeCnh,
                    rotuloCustomizado:
                        'CNH: ${DateHelper.isoParaBr(m.validadeCnh)} (${DateHelper.textoPrazo(m.validadeCnh)})',
                  ),
                  if (m.exigeToxicologico && m.validadeToxicologico != null)
                    SemaforoBadge(
                      dataIso: m.validadeToxicologico!,
                      rotuloCustomizado:
                          'Tox.: ${DateHelper.isoParaBr(m.validadeToxicologico)} (${DateHelper.textoPrazo(m.validadeToxicologico!)})',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPainelDetalhes(MotoristaModel m) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          m.nome,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text('CPF: ${Validators.formatarCpf(m.cpf)} • Categoria ${m.categoriaCnh}'),
        Text('Telefone: ${m.telefone} • Status: ${m.status}'),
        const SizedBox(height: 16),
        const Text(
          'Histórico de Veículos',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_historicoSelecionado.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Nenhum vínculo registrado para este motorista.'),
            ),
          )
        else
          ..._historicoSelecionado.map(
            (v) => Card(
              child: ListTile(
                leading: Icon(
                  v.isAtivo ? Icons.local_shipping : Icons.history,
                  color: v.isAtivo ? Colors.green : Colors.grey,
                ),
                title: Text('${v.placaVeiculo ?? '-'} — ${v.modeloVeiculo ?? ''}'),
                subtitle: Text(
                  v.isAtivo
                      ? 'Ativo desde ${DateHelper.isoParaBr(v.dataInicio)}'
                      : 'De ${DateHelper.isoParaBr(v.dataInicio)} até ${DateHelper.isoParaBr(v.dataFim)}',
                ),
                trailing: Text(
                  v.isAtivo ? 'ATIVO' : 'ENCERRADO',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: v.isAtivo ? Colors.green.shade800 : Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          ),
      ],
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
                hintText: 'Buscar por nome ou CPF...',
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
              children: ['Todos', 'Ativo', 'Inativo'].map((status) {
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
                : _motoristas.isEmpty
                    ? const Center(child: Text('Nenhum motorista cadastrado.'))
                    : isTablet
                        ? Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _motoristas.length,
                                  itemBuilder: (_, i) => _buildCardMotorista(
                                    _motoristas[i],
                                    selecionado: _selecionado?.id == _motoristas[i].id,
                                  ),
                                ),
                              ),
                              const VerticalDivider(width: 1),
                              Expanded(
                                flex: 5,
                                child: _selecionado != null
                                    ? _buildPainelDetalhes(_selecionado!)
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _motoristas.length,
                            itemBuilder: (_, i) => _buildCardMotorista(_motoristas[i]),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add),
        label: const Text('Motorista'),
      ),
    );
  }
}

extension _FirstOrNullExt<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
