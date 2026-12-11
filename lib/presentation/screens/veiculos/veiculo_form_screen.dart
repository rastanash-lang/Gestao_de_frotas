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
  late final TextEditingController _capacidadeController;
  late final TextEditingController _valorVenalController;
  late final TextEditingController _ufController;

  String _tipo = 'PASSAGEIRO ONIBUS';
  String _status = 'Ativo';
  DateTime _dataVistoria = DateTime.now().add(const Duration(days: 180));
  DateTime? _validadeTacografo;
  bool _salvando = false;

  static const List<String> _tipos = [
    'MISTO CAMIONETA',
    'PAS/MICROONIB',
    'PAS/ONIBUS',
    'PASSAGEIRO MICROONIBUS',
    'PASSAGEIRO ONIBUS',
    'RESERVA',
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
    _capacidadeController = TextEditingController(
      text: v?.capacidade != null ? v!.capacidade.toString() : '',
    );
    _valorVenalController = TextEditingController(
      text: v?.valorVenal != null
          ? v!.valorVenal!.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _ufController = TextEditingController(text: v?.ufEmplacamento ?? '');

    if (v != null) {
      final tipoNormalizado = v.tipo.trim().toUpperCase();
      final encontrado = _tipos.firstWhere(
        (t) => t.toUpperCase() == tipoNormalizado,
        orElse: () => _tipos.contains(v.tipo) ? v.tipo : 'PASSAGEIRO ONIBUS',
      );
      _tipo = encontrado;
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
    _capacidadeController.dispose();
    _valorVenalController.dispose();
    _ufController.dispose();
    super.dispose();
  }

  String _resumoAnosDeUso() {
    final ano = int.tryParse(_anoController.text.trim());
    if (ano == null || ano < 1950 || ano > DateTime.now().year + 1) {
      return '';
    }
    final anos = DateTime.now().year - ano;
    if (anos <= 0) return '0 anos de uso';
    if (anos == 1) return '1 ano de uso';
    return '$anos anos de uso';
  }

  double? _parseValorVenal(String texto) {
    final limpo = texto.replaceAll('R\$', '').trim();
    if (limpo.isEmpty) return null;
    if (limpo.contains(',')) {
      return double.tryParse(limpo.replaceAll('.', '').replaceAll(',', '.'));
    }
    return double.tryParse(limpo);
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
      final capTexto = _capacidadeController.text.trim();
      final capacidade = capTexto.isEmpty ? null : int.tryParse(capTexto);
      final valorVenal = _parseValorVenal(_valorVenalController.text);
      final ufTexto = _ufController.text.trim().toUpperCase();
      final uf = ufTexto.isEmpty ? null : ufTexto;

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
        capacidade: capacidade,
        limparCapacidade: capacidade == null,
        valorVenal: valorVenal,
        limparValorVenal: valorVenal == null,
        ufEmplacamento: uf,
        limparUfEmplacamento: uf == null,
        status: _status,
        dataVistoria: DateHelper.dateToIso(_dataVistoria),
        validadeTacografo: _validadeTacografo != null
            ? DateHelper.dateToIso(_validadeTacografo!)
            : null,
        limparValidadeTacografo: _validadeTacografo == null,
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
    final anosUsoTexto = _resumoAnosDeUso();

    return Scaffold(
      appBar: AppBar(
        title: Text(editando ? 'Editar Veículo' : 'Novo Veículo'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _placaController,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[A-Za-z0-9-]'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Placa *',
                          hintText: 'Ex: LPR-4H72',
                          prefixIcon: Icon(Icons.confirmation_number),
                        ),
                        validator: (v) {
                          if (v == null || !Validators.validarPlaca(v)) {
                            return 'Placa inválida';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _modeloController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Modelo / Descrição *',
                          prefixIcon: Icon(Icons.directions_bus),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Informe o modelo'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _tipo,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Categoria / Tipo *',
                        ),
                        items: _tipos
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _tipo = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _anoController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: 'Ano Fab. *',
                          helperText:
                              anosUsoTexto.isNotEmpty ? anosUsoTexto : null,
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final ano = int.tryParse(v ?? '');
                          if (ano == null || ano < 1970 || ano > 2035) {
                            return 'Ano inválido';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _capacidadeController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Capacidade (CAP)',
                          hintText: 'Ex: 46',
                          prefixIcon: Icon(Icons.event_seat),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _valorVenalController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Valor Venal (R\$)',
                          hintText: 'Ex: 80.267,00',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _ufController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Estado / UF',
                          hintText: 'Ex: GO ou DF',
                          prefixIcon: Icon(Icons.map_outlined),
                        ),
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
                  subtitle: Text(
                    DateHelper.dateToIso(_dataVistoria)
                        .split('-')
                        .reversed
                        .join('/'),
                  ),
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
                        ? DateHelper.dateToIso(_validadeTacografo!)
                            .split('-')
                            .reversed
                            .join('/')
                        : 'Não informado',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_validadeTacografo != null)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () =>
                              setState(() => _validadeTacografo = null),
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
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(_salvando ? 'Salvando...' : 'Salvar Veículo'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
