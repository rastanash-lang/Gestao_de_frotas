import 'package:flutter/material.dart';
import '../../../core/utils/currency_helper.dart';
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

  Future<List<_MotoristaSeletorItem>> _montarItensSeletor(
    VeiculoModel veiculoAtual,
    List<MotoristaModel> motoristasAtivos,
  ) async {
    final outroVeiculoPorMotorista = <String, String>{};

    for (final m in motoristasAtivos) {
      try {
        final historico = await _vinculoRepo.listarHistoricoDoMotorista(m.id);
        final emOutroVeiculo = historico.firstWhere(
          (v) => v.isAtivo && v.veiculoId != veiculoAtual.id,
        );

        final placa = emOutroVeiculo.placaVeiculo;
        final modelo = emOutroVeiculo.modeloVeiculo;
        if (placa != null && placa.isNotEmpty) {
          outroVeiculoPorMotorista[m.id] =
              (modelo != null && modelo.isNotEmpty) ? '$placa • $modelo' : placa;
        } else {
          outroVeiculoPorMotorista[m.id] = emOutroVeiculo.veiculoId;
        }
      } on StateError {
        // Sem vínculo ativo em outro veículo
      } catch (_) {
        // O bloqueio definitivo continua garantido no VinculoRepository.
      }
    }

    final itens = <_MotoristaSeletorItem>[];
    for (final m in motoristasAtivos) {
      final cnhVencida = DateHelper.estaVencido(m.validadeCnh);
      final toxVencido = m.exigeToxicologico &&
          (m.validadeToxicologico == null ||
              m.validadeToxicologico!.trim().isEmpty ||
              DateHelper.estaVencido(m.validadeToxicologico));

      itens.add(
        _MotoristaSeletorItem(
          motorista: m,
          cnhVencida: cnhVencida,
          toxicologicoVencido: toxVencido,
          outroVeiculoDescricao: outroVeiculoPorMotorista[m.id],
        ),
      );
    }

    return itens;
  }

  Future<void> _abrirDialogoVincular() async {
    final veiculo = _veiculo;
    if (veiculo == null) return;

    if (veiculo.status != 'Ativo') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'O veículo ${veiculo.placa} está "${veiculo.status}". Apenas veículos Ativos podem receber vínculo.',
          ),
        ),
      );
      return;
    }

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
                    decoration: const InputDecoration(
                      labelText: 'Selecione o motorista',
                    ),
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
    final v = _veiculo;
    final nomeMotorista = vinculo.nomeMotorista ?? 'este motorista';
    final placaStr = v != null ? ' do veículo ${v.placa}' : '';

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar encerramento de vínculo'),
        content: Text(
          'Deseja desfazer/encerrar o vínculo de $nomeMotorista$placaStr?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Encerrar vínculo'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
                            '${v.modelo} (${v.ano} • ${v.textoAnosDeUso})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Placa: ${v.placa} • Categoria: ${v.tipo} • Status: ${v.status}',
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              if (v.capacidade != null)
                                Chip(
                                  avatar: const Icon(Icons.event_seat, size: 16),
                                  label: Text('Capacidade: ${v.capacidade} lug.'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (v.valorVenal != null)
                                Chip(
                                  avatar: const Icon(Icons.attach_money, size: 16),
                                  label: Text(
                                    'Valor Venal: ${CurrencyHelper.formatar(v.valorVenal!)}',
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (v.ufEmplacamento != null &&
                                  v.ufEmplacamento!.isNotEmpty)
                                Chip(
                                  avatar: const Icon(Icons.map_outlined, size: 16),
                                  label: Text('Estado: ${v.ufEmplacamento}'),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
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
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const Text(
                        'Motoristas Vinculados',
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed:
                            v.status == 'Ativo' ? _abrirDialogoVincular : null,
                        icon: const Icon(Icons.person_add),
                        label: const Text('Vincular'),
                      ),
                    ],
                  ),
                  if (v.status != 'Ativo') ...[
                    const SizedBox(height: 6),
                    Text(
                      'Veículo "${v.status}": apenas veículos Ativos permitem novos vínculos.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (_vinculosAtivos.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nenhum motorista vinculado no momento.',
                            ),
                            if (v.status == 'Ativo') ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _abrirDialogoVincular,
                                icon: const Icon(Icons.person_add),
                                label: const Text('Vincular motorista'),
                              ),
                            ],
                          ],
                        ),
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
