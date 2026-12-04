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

class _MotoristaSeletorItem {
  final MotoristaModel motorista;
  final bool cnhVencida;
  final bool toxicologicoVencido;
  final String? outroVeiculoDescricao;

  const _MotoristaSeletorItem({
    required this.motorista,
    required this.cnhVencida,
    required this.toxicologicoVencido,
    this.outroVeiculoDescricao,
  });

  bool get temRestricao =>
      cnhVencida || toxicologicoVencido || outroVeiculoDescricao != null;

  List<String> get alertas {
    final itens = <String>[];
    if (cnhVencida) itens.add('CNH vencida');
    if (toxicologicoVencido) itens.add('Toxicológico vencido');
    if (outroVeiculoDescricao != null) {
      itens.add('Em outro veículo ($outroVeiculoDescricao)');
    }
    return itens;
  }
}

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

  DateTime? _parseData(String? iso) {
    if (iso == null || iso.trim().isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  bool _estaVencida(String? iso) {
    final data = _parseData(iso);
    if (data == null) return false;
    final hoje = DateTime.now();
    final diaData = DateTime(data.year, data.month, data.day);
    final diaHoje = DateTime(hoje.year, hoje.month, hoje.day);
    return diaData.isBefore(diaHoje);
  }

  bool _exigeToxicologico(String categoriaCnh) {
    final cat = categoriaCnh.trim().toUpperCase();
    return cat == 'C' || cat == 'D' || cat == 'E';
  }

  Future<List<_MotoristaSeletorItem>> _montarItensSeletor(
    VeiculoModel veiculoAtual,
    List<MotoristaModel> motoristasAtivos,
  ) async {
    final Map<String, VinculoModel> vinculoAtivoPorMotorista = {};

    for (final m in motoristasAtivos) {
      try {
        final ativosMotorista = await _vinculoRepo.listarAtivosDoMotorista(m.id);
        final emOutroVeiculo = ativosMotorista.firstWhere(
          (v) => v.isAtivo && v.veiculoId != veiculoAtual.id,
        );
        vinculoAtivoPorMotorista[m.id] = emOutroVeiculo;
      } on StateError {
        // Sem vínculo ativo em outro veículo
      } catch (_) {
        // O bloqueio oficial continua garantido no VinculoRepository.criarVinculo.
      }
    }

    final Map<String, VeiculoModel> cacheVeiculos = {};

    Future<String?> resolverDescricaoOutroVeiculo(VinculoModel vinculo) async {
      final outroId = vinculo.veiculoId;
      if (outroId.isEmpty) return 'outro veículo';

      if (cacheVeiculos.containsKey(outroId)) {
        final v = cacheVeiculos[outroId];
        return v != null ? '${v.placa} • ${v.modelo}' : outroId;
      }

      try {
        final v = await _veiculoRepo.buscarPorId(outroId);
        cacheVeiculos[outroId] = v;
        if (v != null) {
          return '${v.placa} • ${v.modelo}';
        }
      } catch (_) {
        cacheVeiculos[outroId] = null;
      }
      return outroId;
    }

    final itens = <_MotoristaSeletorItem>[];
    for (final m in motoristasAtivos) {
      final cnhVencida = _estaVencida(m.validadeCnh);
      final exigeTox = _exigeToxicologico(m.categoriaCnh);
      final toxVencido = exigeTox &&
          (m.validadeToxicologico == null ||
              m.validadeToxicologico!.trim().isEmpty ||
              _estaVencida(m.validadeToxicologico));

      final vinculoOutro = vinculoAtivoPorMotorista[m.id];
      final outroDesc = vinculoOutro != null
          ? await resolverDescricaoOutroVeiculo(vinculoOutro)
          : null;

      itens.add(
        _MotoristaSeletorItem(
          motorista: m,
          cnhVencida: cnhVencida,
          toxicologicoVencido: toxVencido,
          outroVeiculoDescricao: outroDesc,
        ),
      );
    }

    return itens;
  }

  Future<void> _abrirDialogoVincular() async {
    final veiculo = _veiculo;
    if (veiculo == null) return;

    final motoristasAtivos =
        await _motoristaRepo.listarTodos(statusFiltro: 'Ativo');
    if (!mounted) return;

    if (motoristasAtivos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nenhum motorista ativo disponível para vínculo.'),
        ),
      );
      return;
    }

    final itensSeletor = await _montarItensSeletor(veiculo, motoristasAtivos);
    if (!mounted) return;

    MotoristaModel? escolhido = itensSeletor.first.motorista;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final itemSelecionado = itensSeletor.firstWhere(
            (item) => item.motorista.id == escolhido?.id,
            orElse: () => itensSeletor.first,
          );

          return AlertDialog(
            title: const Text('Vincular Motorista'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<MotoristaModel>(
                    initialValue: escolhido,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Selecione o motorista'),
                    items: itensSeletor.map((item) {
                      final m = item.motorista;
                      final resumoRestricao = item.alertas.join(' • ');

                      return DropdownMenuItem<MotoristaModel>(
                        value: m,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                if (item.temRestricao) ...[
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 16,
                                    color: Colors.amber.shade800,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    '${m.nome} (CNH ${m.categoriaCnh})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: item.temRestricao
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (item.temRestricao)
                              Text(
                                resumoRestricao,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) => setDialogState(() => escolhido = val),
                  ),
                  if (itemSelecionado.temRestricao) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 16,
                                color: Colors.red.shade800,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Restrição sinalizada',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ...itemSelecionado.alertas.map(
                            (alerta) => Text(
                              '• $alerta',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.red.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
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
          );
        },
      ),
    );

    if (confirmar != true || escolhido == null) return;

    try {
      await _vinculoRepo.criarVinculo(veiculo: veiculo, motorista: escolhido!);
      _houveAlteracao = true;
      await _carregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${escolhido!.nome} vinculado ao veículo ${veiculo.placa}.',
          ),
        ),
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
          title: Text(
            v != null ? '${v.placa} • ${v.modelo}' : 'Detalhes do Veículo',
          ),
          actions: [
            if (v != null)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  final editou = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => VeiculoFormScreen(veiculo: v),
                    ),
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
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Placa: ${v.placa} • Tipo: ${v.tipo} • Status: ${v.status}',
                          ),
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
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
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
