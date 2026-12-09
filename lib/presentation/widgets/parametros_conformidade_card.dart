import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/repositories/configuracao_repository.dart';

class ParametrosConformidadeCard extends StatefulWidget {
  final ConfiguracaoRepository repository;
  final VoidCallback? onSaved;

  const ParametrosConformidadeCard({
    super.key,
    required this.repository,
    this.onSaved,
  });

  @override
  State<ParametrosConformidadeCard> createState() =>
      _ParametrosConformidadeCardState();
}

class _ParametrosConformidadeCardState
    extends State<ParametrosConformidadeCard> {
  final _amareloCtrl = TextEditingController();
  final _vermelhoCtrl = TextEditingController();
  final _toleranciaCtrl = TextEditingController();

  final List<String> _todasCategorias = ['A', 'B', 'C', 'D', 'E'];
  Set<String> _categoriasSelecionadas = {'C', 'D', 'E'};
  bool _bloquearVinculo = true;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final params = await widget.repository.carregar();
    if (!mounted) return;
    setState(() {
      _amareloCtrl.text = params.diasAlertaAmarelo.toString();
      _vermelhoCtrl.text = params.diasAlertaVermelho.toString();
      _toleranciaCtrl.text = params.diasToleranciaCnh.toString();
      _categoriasSelecionadas = params.listaCategoriasToxicologico.toSet();
      _bloquearVinculo = params.bloquearVinculoVencido;
      _carregando = false;
    });
  }

  Future<void> _salvar() async {
    final amarelo = int.tryParse(_amareloCtrl.text.trim()) ?? 30;
    final vermelho = int.tryParse(_vermelhoCtrl.text.trim()) ?? 15;
    final tolerancia = int.tryParse(_toleranciaCtrl.text.trim()) ?? 0;

    final novosParams = ParametrosConformidade(
      diasAlertaAmarelo: amarelo,
      diasAlertaVermelho: vermelho,
      diasToleranciaCnh: tolerancia,
      categoriasToxicologico: _categoriasSelecionadas.join(','),
      bloquearVinculoVencido: _bloquearVinculo,
    );

    await widget.repository.salvar(novosParams);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Parâmetros de conformidade salvos com sucesso!'),
      ),
    );
    widget.onSaved?.call();
  }

  @override
  void dispose() {
    _amareloCtrl.dispose();
    _vermelhoCtrl.dispose();
    _toleranciaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Parâmetros de Conformidade',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _amareloCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Alerta Amarelo (dias)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _vermelhoCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Alerta Crítico (dias)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _toleranciaCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Tolerância após vencimento CNH (dias)',
                helperText: '0 = bloqueio imediato; 30 = tolerância legal CTB',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Categorias que exigem Exame Toxicológico:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _todasCategorias.map((cat) {
                final selecionada = _categoriasSelecionadas.contains(cat);
                return FilterChip(
                  label: Text('Cat. $cat'),
                  selected: selecionada,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _categoriasSelecionadas.add(cat);
                      } else {
                        _categoriasSelecionadas.remove(cat);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bloquear vínculo com documento vencido'),
              subtitle: const Text(
                'Impede vincular motorista com CNH ou Toxicológico vencido',
              ),
              value: _bloquearVinculo,
              onChanged: (val) => setState(() => _bloquearVinculo = val),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _salvar,
                icon: const Icon(Icons.save),
                label: const Text('Salvar Parâmetros'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
