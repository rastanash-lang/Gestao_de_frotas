import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/services/cnh_qr_parser_service.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/motorista_model.dart';
import '../../../data/repositories/configuracao_repository.dart';
import '../../../data/repositories/motorista_repository.dart';
import 'cnh_scanner_screen.dart';

class _CpfInputFormatter extends TextInputFormatter {
  static const int _maxDigits = 11;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newRawDigits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (newRawDigits.length > _maxDigits) {
      return oldValue;
    }

    final formattedText = _formatCpf(newRawDigits);

    final selectionOffset =
        newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = newValue.text
        .substring(0, selectionOffset)
        .replaceAll(RegExp(r'\D'), '')
        .length;

    final newCursorOffset = _cursorOffsetForDigitCount(
      formattedText,
      digitsBeforeCursor,
    );

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: newCursorOffset),
      composing: TextRange.empty,
    );
  }

  String _formatCpf(String digits) {
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i == 3 || i == 6) {
        buffer.write('.');
      } else if (i == 9) {
        buffer.write('-');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  int _cursorOffsetForDigitCount(String formatted, int digitCount) {
    if (digitCount <= 0) return 0;

    int seenDigits = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (RegExp(r'\d').hasMatch(formatted[i])) {
        seenDigits++;
        if (seenDigits == digitCount) {
          return i + 1;
        }
      }
    }
    return formatted.length;
  }
}

class MotoristaFormScreen extends StatefulWidget {
  final MotoristaModel? motorista;

  const MotoristaFormScreen({super.key, this.motorista});

  @override
  State<MotoristaFormScreen> createState() => _MotoristaFormScreenState();
}

class _MotoristaFormScreenState extends State<MotoristaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = MotoristaRepository();

  late final TextEditingController _nomeController;
  late final TextEditingController _cpfController;
  late final TextEditingController _telefoneController;

  String _categoriaCnh = 'D';
  String _status = 'Ativo';
  DateTime _validadeCnh = DateTime.now().add(const Duration(days: 180));
  DateTime? _validadeToxicologico;
  bool _salvando = false;

  static const List<String> _categorias = ['A', 'B', 'AB', 'C', 'D', 'E'];
  static const List<String> _statusOpcoes = ['Ativo', 'Inativo'];

  bool get _exigeToxicologico => ConfiguracaoRepository
      .atual.listaCategoriasToxicologico
      .contains(_categoriaCnh.toUpperCase());

  @override
  void initState() {
    super.initState();
    final m = widget.motorista;
    _nomeController = TextEditingController(text: m?.nome ?? '');
    _cpfController = TextEditingController(
      text: m != null ? Validators.formatarCpf(m.cpf) : '',
    );
    _telefoneController = TextEditingController(text: m?.telefone ?? '');

    if (m != null) {
      _categoriaCnh =
          _categorias.contains(m.categoriaCnh) ? m.categoriaCnh : 'D';
      _status = _statusOpcoes.contains(m.status) ? m.status : 'Ativo';
      _validadeCnh = DateTime.tryParse(m.validadeCnh) ?? _validadeCnh;
      if (m.validadeToxicologico != null &&
          m.validadeToxicologico!.isNotEmpty) {
        _validadeToxicologico = DateTime.tryParse(m.validadeToxicologico!);
      }
    } else if (_exigeToxicologico) {
      _validadeToxicologico = DateTime.now().add(const Duration(days: 180));
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _cpfController.dispose();
    _telefoneController.dispose();
    super.dispose();
  }

  Future<void> _escanearQrCodeCnh() async {
    final dados = await Navigator.of(context).push<DadosCnhLida>(
      MaterialPageRoute(builder: (_) => const CnhScannerScreen()),
    );

    if (dados == null || !mounted) return;

    if (!dados.temAlgumDado) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('QR Code Criptografado / Padrão VIO'),
          content: Text(
            'O QR Code foi lido pela câmera, mas este modelo de CNH possui assinatura digital criptografada pelo SERPRO (padrão VIO) que exige validação na chave pública do DENATRAN.\n\n'
            'Preencha os dados manualmente ou importe via CSV.\n\n'
            'Diagnóstico técnico:\n${dados.diagnostico}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
      return;
    }

    final preenchidos = <String>[];
    setState(() {
      if (dados.cpf != null && dados.cpf!.length == 11) {
        _cpfController.text = Validators.formatarCpf(dados.cpf!);
        preenchidos.add('CPF');
      }
      if (dados.nome != null && dados.nome!.isNotEmpty) {
        _nomeController.text = dados.nome!;
        preenchidos.add('Nome');
      }
      if (dados.categoria != null && _categorias.contains(dados.categoria)) {
        _categoriaCnh = dados.categoria!;
        preenchidos.add('Categoria');
        if (_exigeToxicologico && _validadeToxicologico == null) {
          _validadeToxicologico = DateTime.now().add(const Duration(days: 180));
        }
      }
      if (dados.validadeCnh != null) {
        _validadeCnh = dados.validadeCnh!;
        preenchidos.add('Validade');
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Campos preenchidos (${preenchidos.join(', ')})! Confira antes de salvar.',
        ),
      ),
    );
  }

  Future<void> _selecionarData({required bool isToxicologico}) async {
    final inicial = isToxicologico
        ? (_validadeToxicologico ??
            DateTime.now().add(const Duration(days: 180)))
        : _validadeCnh;

    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2045),
      locale: const Locale('pt', 'BR'),
    );

    if (escolhida != null) {
      setState(() {
        if (isToxicologico) {
          _validadeToxicologico = escolhida;
        } else {
          _validadeCnh = escolhida;
        }
      });
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    if (_exigeToxicologico && _validadeToxicologico == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Informe a validade do exame toxicológico para CNH categoria $_categoriaCnh.',
          ),
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final base = widget.motorista ??
          MotoristaModel(
            id: '',
            nome: '',
            cpf: '',
            telefone: '',
            categoriaCnh: _categoriaCnh,
            validadeCnh: DateHelper.dateToIso(_validadeCnh),
            status: _status,
            createdAt: DateHelper.nowIsoTimestamp(),
            updatedAt: DateHelper.nowIsoTimestamp(),
          );

      final modelo = base.copyWith(
        nome: _nomeController.text.trim(),
        cpf: Validators.limparCpf(_cpfController.text),
        telefone: _telefoneController.text.trim(),
        categoriaCnh: _categoriaCnh,
        validadeCnh: DateHelper.dateToIso(_validadeCnh),
        validadeToxicologico: _validadeToxicologico != null
            ? DateHelper.dateToIso(_validadeToxicologico!)
            : null,
        status: _status,
      );

      if (widget.motorista == null) {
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
    final editando = widget.motorista != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editando ? 'Editar Motorista' : 'Novo Motorista'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OutlinedButton.icon(
              onPressed: _salvando ? null : _escanearQrCodeCnh,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Escanear QR Code da CNH'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nomeController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nome completo *',
                prefixIcon: Icon(Icons.person),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Informe o nome do motorista'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _cpfController,
              keyboardType: TextInputType.number,
              maxLength: 14,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                maxLength,
              }) =>
                  null,
              inputFormatters: [
                _CpfInputFormatter(),
              ],
              decoration: const InputDecoration(
                labelText: 'CPF (11 dígitos) *',
                hintText: '000.000.000-00',
                prefixIcon: Icon(Icons.badge),
              ),
              validator: (v) {
                if (v == null || !Validators.validarCpf(v)) {
                  return 'CPF inválido';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _telefoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Telefone / WhatsApp *',
                prefixIcon: Icon(Icons.phone),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Informe o telefone'
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _categoriaCnh,
                    decoration: const InputDecoration(
                      labelText: 'Categoria CNH *',
                    ),
                    items: _categorias
                        .map((c) =>
                            DropdownMenuItem(value: c, child: Text('Cat. $c')))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _categoriaCnh = val;
                        if (_exigeToxicologico &&
                            _validadeToxicologico == null) {
                          _validadeToxicologico =
                              DateTime.now().add(const Duration(days: 180));
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status *',
                    ),
                    items: _statusOpcoes
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _status = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.grey.shade400),
              ),
              leading: const Icon(Icons.credit_card),
              title: const Text('Validade da CNH *'),
              subtitle: Text(DateHelper.dateToIso(_validadeCnh)
                  .split('-')
                  .reversed
                  .join('/')),
              trailing: const Icon(Icons.calendar_today),
              onTap: () => _selecionarData(isToxicologico: false),
            ),
            if (_exigeToxicologico) ...[
              const SizedBox(height: 14),
              ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.grey.shade400),
                ),
                leading: const Icon(Icons.science),
                title: const Text('Validade do Exame Toxicológico *'),
                subtitle: Text(
                  _validadeToxicologico != null
                      ? DateHelper.dateToIso(_validadeToxicologico!)
                          .split('-')
                          .reversed
                          .join('/')
                      : 'Selecionar data',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selecionarData(isToxicologico: true),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save),
              label: Text(_salvando ? 'Salvando...' : 'Salvar Motorista'),
            ),
          ],
        ),
      ),
    );
  }
}
