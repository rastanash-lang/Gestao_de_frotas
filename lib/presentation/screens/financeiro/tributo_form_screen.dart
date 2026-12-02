import 'package:flutter/material.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/models/veiculo_model.dart';
import '../../../data/repositories/tributo_repository.dart';
import '../../../data/repositories/veiculo_repository.dart';

class TributoFormScreen extends StatefulWidget {
  const TributoFormScreen({super.key});

  @override
  State<TributoFormScreen> createState() => _TributoFormScreenState();
}

class _TributoFormScreenState extends State<TributoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _veiculoRepo = VeiculoRepository();
  final _tributoRepo = TributoRepository();
  final _valorController = TextEditingController();
  final _anoController = TextEditingController(text: DateTime.now().year.toString());

  List<VeiculoModel> _veiculos = [];
  VeiculoModel? _veiculoSelecionado;
  String _tipoTributo = 'IPVA';
  int _totalParcelas = 1;
  DateTime _primeiroVencimento = DateTime.now().add(const Duration(days: 15));
  bool _jaPago = false;
  bool _carregandoVeiculos = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregarVeiculos();
  }

  @override
  void dispose() {
    _valorController.dispose();
    _anoController.dispose();
    super.dispose();
  }

  Future<void> _carregarVeiculos() async {
    final lista = await _veiculoRepo.listarTodos();
    if (!mounted) return;
    setState(() {
      _veiculos = lista;
      _veiculoSelecionado = lista.isNotEmpty ? lista.first : null;
      _carregandoVeiculos = false;
    });
  }

  List<DateTime> _gerarDatasVencimento() {
    return List.generate(_totalParcelas, (index) {
      final ano = _primeiroVencimento.year;
      final mesTotal = _primeiroVencimento.month + index;
      final anoAjustado = ano + ((mesTotal - 1) ~/ 12);
      final mesAjustado = ((mesTotal - 1) % 12) + 1;
      final ultimoDiaMes = DateTime(anoAjustado, mesAjustado + 1, 0).day;
      final diaAjustado =
          _primeiroVencimento.day > ultimoDiaMes ? ultimoDiaMes : _primeiroVencimento.day;
      return DateTime(anoAjustado, mesAjustado, diaAjustado);
    });
  }

  Future<void> _escolherDataInicial() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _primeiroVencimento,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('pt', 'BR'),
    );
    if (escolhida != null) {
      setState(() => _primeiroVencimento = escolhida);
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_veiculoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cadastre um veículo antes de lançar tributos.')),
      );
      return;
    }

    final valorTotal = CurrencyHelper.parse(_valorController.text);
    if (valorTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor maior que zero.')),
      );
      return;
    }

    final ano = int.parse(_anoController.text.trim());
    final datas = _gerarDatasVencimento();
    final pagas =
        _totalParcelas == 1 && _jaPago ? [true] : List<bool>.filled(_totalParcelas, false);

    setState(() => _salvando = true);
    try {
      await _tributoRepo.criarTributoComParcelas(
        veiculoId: _veiculoSelecionado!.id,
        tipoTributo: _tipoTributo,
        anoExercicio: ano,
        totalParcelas: _totalParcelas,
        valorTotal: valorTotal,
        datasVencimento: datas,
        parcelasJaPagas: pagas,
      );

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
    final valorNumerico = CurrencyHelper.parse(_valorController.text);
    final valorEstimadoParcela =
        _totalParcelas > 0 ? valorNumerico / _totalParcelas : 0.0;
    final datasPrevistas = _gerarDatasVencimento();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lançar Tributo (IPVA / Licenciamento)'),
      ),
      body: _carregandoVeiculos
          ? const Center(child: CircularProgressIndicator())
          : _veiculos.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nenhum veículo encontrado. Cadastre um veículo na aba Veículos primeiro.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      DropdownButtonFormField<VeiculoModel>(
                        initialValue: _veiculoSelecionado,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Veículo *',
                          prefixIcon: Icon(Icons.local_shipping),
                        ),
                        items: _veiculos
                            .map(
                              (v) => DropdownMenuItem(
                                value: v,
                                child: Text('${v.placa} • ${v.modelo}'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _veiculoSelecionado = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _tipoTributo,
                              decoration: const InputDecoration(labelText: 'Tipo *'),
                              items: const [
                                DropdownMenuItem(value: 'IPVA', child: Text('IPVA')),
                                DropdownMenuItem(
                                  value: 'Licenciamento',
                                  child: Text('Licenciamento'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _tipoTributo = val);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _anoController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Ano Exercício *',
                              ),
                              validator: (v) {
                                final a = int.tryParse(v ?? '');
                                if (a == null || a < 2015 || a > 2035) {
                                  return 'Ano inválido';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _valorController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Valor Total (ex: 1850,00) *',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          if (CurrencyHelper.parse(v ?? '') <= 0) {
                            return 'Informe um valor válido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: _totalParcelas,
                        decoration: const InputDecoration(
                          labelText: 'Forma de Pagamento / Parcelas *',
                          prefixIcon: Icon(Icons.payments),
                        ),
                        items: [
                          const DropdownMenuItem(value: 1, child: Text('Cota Única (1x)')),
                          ...List.generate(
                            11,
                            (i) => DropdownMenuItem(
                              value: i + 2,
                              child: Text('Parcelado em ${i + 2}x'),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _totalParcelas = val;
                              if (_totalParcelas > 1) _jaPago = false;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      ListTile(
                        tileColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(color: Colors.grey.shade400),
                        ),
                        leading: const Icon(Icons.event),
                        title: Text(
                          _totalParcelas == 1
                              ? 'Data de Vencimento *'
                              : 'Vencimento da 1ª Parcela *',
                        ),
                        subtitle: Text(
                          DateHelper.dateToIso(_primeiroVencimento)
                              .split('-')
                              .reversed
                              .join('/'),
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: _escolherDataInicial,
                      ),
                      if (_totalParcelas == 1) ...[
                        const SizedBox(height: 8),
                        SwitchListTile(
                          tileColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          title: const Text('Já está pago'),
                          value: _jaPago,
                          onChanged: (val) => setState(() => _jaPago = val),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Prévia das Parcelas (${CurrencyHelper.formatar(valorEstimadoParcela)} / parcela)',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              ...List.generate(datasPrevistas.length, (idx) {
                                final dIso = DateHelper.dateToIso(datasPrevistas[idx]);
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Text(
                                    'Parcela ${idx + 1}/$_totalParcelas — Venc.: ${DateHelper.isoParaBr(dIso)}',
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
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
                            : const Icon(Icons.check),
                        label: Text(_salvando ? 'Salvando...' : 'Salvar Lançamento'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
