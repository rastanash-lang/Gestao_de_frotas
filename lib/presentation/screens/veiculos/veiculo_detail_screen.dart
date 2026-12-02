import 'package:flutter/material.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/models/motorista_model.dart';
import '../../../data/models/veiculo_model.dart';
import '../../../data/models/vinculo_model.dart';
import '../../../data/repositories/motorista_repository.dart';
import '../../../data/repositories/veiculo_repository.dart';
import '../../../data/repositories/vinculo_repository.dart';
import '../../widgets/semaforo_badge.dart';
import 'veiculo_form_screen.dart';

class VeiculoDetailScreen extends StatefulWidget {
  final String veiculoId;

  const VeiculoDetailScreen({super.key, required this.veiculoId});

  @override
  State<VeiculoDetailScreen> createState() => _VeiculoDetailScreenState();
}

class _VeiculoDetailScreenState extends State<VeiculoDetailScreen> {
  final _veiculoRepo = VeiculoRepository();
  final _motoristaRepo = MotoristaRepository();
  final _vinculoRepo = VinculoRepository();

  VeiculoModel? _veiculo;
  List<VinculoModel> _vinculosAtivos = [];
  List<VinculoModel> _historicoVinculos = [];
  bool _carregando = true;
  bool _houveAlteracao = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final v = await _veiculoRepo.buscarPorId(widget.veiculoId);
      if (v == null) {
        if (!mounted) return;
        Navigator.of(context).pop(_houveAlteracao);
        return;
      }

      final ativos = await _vinculoRepo.listarAtivosDoVeiculo(v.id);
      final hist = await _vinculoRepo.listarHistoricoDoVeiculo(v.id);

      if (!mounted) return;
      setState(() {
        _veiculo = v;
        _vinculosAtivos = ativos;
        _historicoVinculos = hist;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar detalhes: $e')),
      );
    }
  }

  Future<void> _abrirDialogoVincular() async {
    final veiculo = _veiculo;
    if (veiculo == null) return;

    final motoristasAtivos = await _motoristaRepo.listarTodos(statusFiltro: 'Ativo');
    if (!mounted) return;

    if (motoristasAtivos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum motorista ativo disponível para vínculo.')),
      );
      return;
    }

    MotoristaModel? escolhido = motoristasAtivos.first;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Vincular Motorista'),
          content: DropdownButtonFormField<MotoristaModel>(
            initialValue: escolhido,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Selecione o motorista'),
            items: motoristasAtivos
                .map(
                  (m) => DropdownMenuItem(
                    value: m,
                    child: Text('${m.nome} (CNH ${m.categoriaCnh})'),
                  ),
                )
                .toList(),
            onChanged: (val) => setDialogState(() => escolhido = val),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Vincular'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true || escolhido == null) return;

    try {
      await _vinculoRepo.criarVinculo(veiculo: veiculo, motorista: escolhido!);
      _houveAlteracao = true;
      await _carregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${escolhido!.nome} vinculado ao veículo ${veiculo.placa}.')),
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

  Future<void> _encerrarVinculo(VinculoModel vinculo) async {
    try {
      await _vinculoRepo.encerrarVinculo(vinculo.id);
      _houveAlteracao = true;
      await _carregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vínculo encerrado.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao encerrar vínculo: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _veiculo;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_houveAlteracao);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(v != null ? '${v.placa} • ${v.modelo}' : 'Detalhes do Veículo'),
          actions: [
            if (v != null)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  final editou = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => VeiculoFormScreen(veiculo: v)),
                  );
                  if (editou == true) {
                    _houveAlteracao = true;
                    await _carregar();
                  }
                },
              ),
          ],
        ),
        body: _carregando || v == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${v.modelo} (${v.ano})',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text('Placa: ${v.placa} • Tipo: ${v.tipo} • Status: ${v.status}'),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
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
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Motoristas Vinculados (Ativos)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _abrirDialogoVincular,
                        icon: const Icon(Icons.person_add),
                        label: const Text('Vincular'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_vinculosAtivos.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Nenhum motorista vinculado no momento.'),
                      ),
                    )
                  else
                    ..._vinculosAtivos.map(
                      (vinculo) => Card(
                        child: ListTile(
                          leading: const Icon(Icons.badge, color: Colors.green),
                          title: Text(vinculo.nomeMotorista ?? '-'),
                          subtitle: Text(
                            'Desde ${DateHelper.isoParaBr(vinculo.dataInicio)}',
                          ),
                          trailing: TextButton(
                            onPressed: () => _encerrarVinculo(vinculo),
                            child: const Text('Encerrar'),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  const Text(
                    'Histórico de Vínculos',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_historicoVinculos.isEmpty)
                    const Text('Sem histórico anterior.')
                  else
                    ..._historicoVinculos.map(
                      (h) => Card(
                        child: ListTile(
                          title: Text(h.nomeMotorista ?? '-'),
                          subtitle: Text(
                            h.isAtivo
                                ? 'Ativo desde ${DateHelper.isoParaBr(h.dataInicio)}'
                                : 'De ${DateHelper.isoParaBr(h.dataInicio)} até ${DateHelper.isoParaBr(h.dataFim)}',
                          ),
                          trailing: Text(h.isAtivo ? 'Ativo' : 'Encerrado'),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
