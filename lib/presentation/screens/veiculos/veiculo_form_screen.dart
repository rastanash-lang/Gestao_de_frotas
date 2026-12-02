import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/veiculo_model.dart';
import '../../../data/repositories/veiculo_repository.dart';

class VeiculoFormScreen extends StatefulWidget {
  final VeiculoModel? veiculo;

  const VeiculoFormScreen({super.key, this.veiculo});

  @override
  State<VeiculoFormScreen> createState() => _VeiculoFormScreenState();
}

class _VeiculoFormScreenState extends State<VeiculoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = VeiculoRepository();

  late final TextEditingController _placaController;
  late final TextEditingController _modeloController;
  late final TextEditingController _anoController;

  String _tipo = 'Caminhão';
  String _status = 'Ativo';
  DateTime _dataVistoria = DateTime.now().add(const Duration(days: 180));
  DateTime? _validadeTacografo;
  bool _salvando = false;

  static const List<String> _tipos = [
    'Caminhão',
    'Utilitário',
    'Passeio',
    'Moto',
    'Outro',
  ];
  static const List<String> _statusOpcoes = [
    'Ativo',
    'Em Manutenção',
    'Inativo',
  ];

  @override
  void initState() {
    super.initState();
    final v = widget.veiculo;
    _placaController = TextEditingController(text: v?.placa ?? '');
    _modeloController = TextEditingController(text: v?.modelo ?? '');
    _anoController = TextEditingController(
      text: v != null ? v.ano.toString() : DateTime.now().year.toString(),
    );

    if (v != null) {
      _tipo = _tipos.contains(v.tipo) ? v.tipo : 'Caminhão';
      _status = _statusOpcoes.contains(v.status) ? v.status : 'Ativo';
      _dataVistoria = DateTime.tryParse(v.dataVistoria) ?? _dataVistoria;
      if (v.validadeTacografo != null && v.validadeTacografo!.isNotEmpty) {
        _validadeTacografo = DateTime.tryParse(v.validadeTacografo!);
      }
    }
  }

  @override
  void dispose() {
    _placaController.dispose();
    _modeloController.dispose();
    _anoController.dispose();
    super.dispose();
  }

  Future<void> _selecionarData({required bool isTacografo}) async {
    final inicial = isTacografo
        ? (_validadeTacografo ?? DateTime.now().add(const Duration(days: 180)))
        : _dataVistoria;

    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2045),
      locale: const Locale('pt', 'BR'),
    );

    if (escolhida != null) {
      setState(() {
        if (isTacografo) {
          _validadeTacografo = escolhida;
        } else {
          _dataVistoria = escolhida;
        }
      });
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);
    try {
      final ano = int.parse(_anoController.text.trim());
      final base = widget.veiculo ??
          VeiculoModel(
            id: '',
            placa: '',
            modelo: '',
            ano: ano,
            tipo: _tipo,
            status: _status,
            dataVistoria: DateHelper.dateToIso(_dataVistoria),
            createdAt: DateHelper.nowIsoTimestamp(),
            updatedAt: DateHelper.nowIsoTimestamp(),
          );

      final modelo = base.copyWith(
        placa: Validators.normalizarPlaca(_placaController.text),
        modelo: _modeloController.text.trim(),
        ano: ano,
        tipo: _tipo,
        status: _status,
        dataVistoria: DateHelper.dateToIso(_dataVistoria),
        validadeTacografo: _validadeTacografo != null
            ? DateHelper.dateToIso(_validadeTacografo!)
            : null,
      );

      if (widget.veiculo == null) {
        await _repository.salvar(modelo);
      } else {
        await _repository.atualizar(modelo);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.veiculo != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editando ? 'Editar Veículo' : 'Novo Veículo'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _placaController,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Placa (ex: ABC1D23 ou ABC1234) *',
                prefixIcon: Icon(Icons.confirmation_number),
              ),
              validator: (v) {
                if (v == null || !Validators.validarPlaca(v)) {
                  return 'Placa inválida';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _modeloController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Modelo / Descrição *',
                prefixIcon: Icon(Icons.directions_car),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Informe o modelo' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _anoController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Ano *',
                    ),
                    validator: (v) {
                      final ano = int.tryParse(v ?? '');
                      if (ano == null || ano < 1970 || ano > 2035) {
                        return 'Ano inválido';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _tipo,
                    decoration: const InputDecoration(labelText: 'Tipo *'),
                    items: _tipos
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _tipo = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Status operacional *',
                prefixIcon: Icon(Icons.flag),
              ),
              items: _statusOpcoes
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _status = val);
              },
            ),
            const SizedBox(height: 14),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.grey.shade400),
              ),
              leading: const Icon(Icons.fact_check),
              title: const Text('Próxima Vistoria *'),
              subtitle:
                  Text(DateHelper.dateToIso(_dataVistoria).split('-').reversed.join('/')),
              trailing: const Icon(Icons.calendar_today),
              onTap: () => _selecionarData(isTacografo: false),
            ),
            const SizedBox(height: 14),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.grey.shade400),
              ),
              leading: const Icon(Icons.speed),
              title: const Text('Validade do Tacógrafo (opcional)'),
              subtitle: Text(
                _validadeTacografo != null
                    ? DateHelper.dateToIso(_validadeTacografo!).split('-').reversed.join('/')
                    : 'Não informado',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_validadeTacografo != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _validadeTacografo = null),
                    ),
                  const Icon(Icons.calendar_today),
                ],
              ),
              onTap: () => _selecionarData(isTacografo: true),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save),
              label: Text(_salvando ? 'Salvando...' : 'Salvar Veículo'),
            ),
          ],
        ),
      ),
    );
  }
}
