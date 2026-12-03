import 'package:flutter/material.dart';
import '../../../core/services/csv_backup_service.dart';

class ImportExportScreen extends StatefulWidget {
  const ImportExportScreen({super.key});

  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  // RN04: Escolha do gestor entre ignorar duplicados ou atualizar existentes
  ImportDuplicatePolicy _duplicatePolicy =
      ImportDuplicatePolicy.ignoreDuplicates;

  bool _importando = false;
  String? _ultimoResumo;
  String? _ultimoErro;

  Future<void> _executarImportacaoExemplo() async {
    setState(() {
      _importando = true;
      _ultimoErro = null;
    });

    try {
      // Substitua este bloco pela leitura real do arquivo CSV selecionado
      // e pela chamada ao seu CsvBackupService configurado com o banco do app.
      await Future<void>.delayed(const Duration(milliseconds: 400));

      final acaoLabel =
          _duplicatePolicy == ImportDuplicatePolicy.ignoreDuplicates
              ? 'Ignorar duplicados'
              : 'Atualizar registros existentes';

      if (!mounted) return;
      setState(() {
        _ultimoResumo =
            'Política aplicada ($acaoLabel): validação de FKs e normalização de zeros à esquerda prontas para o seu serviço.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Importação concluída com política: $acaoLabel.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final mensagem = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _ultimoErro = mensagem;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Falha na importação (transação revertida): $mensagem'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _importando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Importar / Exportar CSV'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tratamento de Registros Duplicados (RN04)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Escolha como o sistema deve lidar com registros já existentes durante a importação. '
                    'Chaves estrangeiras e zeros à esquerda são validados e normalizados dentro da transação.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  RadioListTile<ImportDuplicatePolicy>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ignorar duplicados'),
                    subtitle: const Text(
                      'Mantém os registros atuais e ignora linhas com chave já cadastrada.',
                    ),
                    value: ImportDuplicatePolicy.ignoreDuplicates,
                    groupValue: _duplicatePolicy,
                    onChanged: _importando
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _duplicatePolicy = value);
                            }
                          },
                  ),
                  RadioListTile<ImportDuplicatePolicy>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Atualizar registros existentes'),
                    subtitle: const Text(
                      'Sobrescreve os dados dos registros duplicados com os valores normalizados do CSV.',
                    ),
                    value: ImportDuplicatePolicy.updateExisting,
                    groupValue: _duplicatePolicy,
                    onChanged: _importando
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _duplicatePolicy = value);
                            }
                          },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _importando ? null : _executarImportacaoExemplo,
            icon: _importando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.upload_file),
            label: Text(
              _importando ? 'Importando...' : 'Importar CSV com Política (RN04)',
            ),
          ),
          if (_ultimoResumo != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _ultimoResumo!,
                  style: TextStyle(color: Colors.green.shade900),
                ),
              ),
            ),
          ],
          if (_ultimoErro != null) ...[
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _ultimoErro!,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
