Documentação Operacional e Memória do Projeto — Gestão de Frotas (documentacao.md)

Última atualização: 2026-12-04

1. Visão Geral do Estado Atual

O aplicativo Gestão de Frotas é um sistema offline-first em Flutter/Dart (Material 3) com banco SQLite local (PRAGMA foreign_keys = ON e 5 tabelas: veiculos, motoristas, vinculos, tributos, tributo_parcelas), navegação responsiva entre celular (< 600dp) e tablet (>= 600dp), tela de Configurações / Importação e Backup acessada via Icons.settings na AppBar, seção de Relatórios integrada ao fluxo financeiro e recarga de abas via _versaoRecarga.

2. Alterações Implementadas e Validadas

Máscara e Validação de CPF (lib/presentation/screens/motoristas/motorista_form_screen.dart e Validators.validarCpf):

Formatação em tempo real no padrão 000.000.000-00 com limite estrito de 11 dígitos e preservação da posição do cursor ao digitar, apagar ou colar.

Detalhes do Veículo e Vínculo de Motoristas (lib/presentation/screens/veiculos/veiculo_detail_screen.dart e lib/data/repositories/vinculo_repository.dart):

Alinhamento com VinculoRepository.listarHistoricoDoMotorista(motorista.id), DateHelper.estaVencido e motorista.exigeToxicologico, sinalizando visualmente no seletor quando o motorista possui CNH vencida, toxicológico vencido (categorias C, D e E) ou vínculo ativo em outro veículo.

Disponibilização da ação para vincular motorista quando o veículo está Ativo (inclusive no card vazio quando não há motorista vinculado), aviso quando o veículo não está Ativo e confirmação prévia (AlertDialog) ao encerrar/desfazer um vínculo ativo, mantendo o bloqueio definitivo em VinculoRepository.

Filtro de Veículos Vinculados (lib/presentation/screens/veiculos/veiculos_screen.dart):

Adicionado o filtro Vinculados na barra de filtros de veículos, exibindo apenas veículos com vínculos ativos.

Detalhes do Motorista (lib/presentation/screens/motoristas/motoristas_screen.dart):

Abertura dos detalhes completos do motorista e histórico de vínculos ao tocar no item da lista.

Limpeza Visual do Dashboard (lib/presentation/screens/dashboard/dashboard_screen.dart):

Corrigido o corte horizontal no cabeçalho de Resumo Financeiro e Frota e ajustados os cards de Próximos Vencimentos com SemaforoBadge abaixo do subtítulo para evitar quebras estreitas de texto.

RN04 — Política de Duplicados na Importação (lib/core/services/csv_backup_service.dart e lib/presentation/screens/config/import_export_screen.dart):

Adicionado ImportDuplicatePolicy (ignoreDuplicates e updateExisting) em importarArquivoInteligente e restaurarBackupJson, além de atualizadosDuplicados em ResultadoImportacaoCsv, normalização com zero à esquerda, checagem de chaves estrangeiras e execução transacional (PRAGMA foreign_keys = ON).

Financeiro, Confirmação de Pagamento e Relatórios (lib/presentation/screens/financeiro/financeiro_screen.dart, lib/data/repositories/tributo_repository.dart e lib/core/services/relatorio_service.dart):

Diálogo de confirmação (AlertDialog) ao marcar parcela como Pago ou desfazer pagamento, com recarregamento imediato (_carregar()) da lista e dos cards de resumo (Pago, A Pagar e Vencido).

Seção Relatórios na tela do Financeiro com filtro opcional por ano de exercício, botões Relatório Financeiro e Relatório de IPVA (agrupado por motorista via vínculo ativo ou último vínculo), exportação em PDF e CSV, e envio via WhatsApp e E-mail.

3. Status de Compilação, Avisos e Pendências

Compilação / Análise: O fluxo de análise estática é executado via GitHub Actions (.github/workflows/build-apk.yml) com flutter analyze --no-fatal-infos. Avisos info (deprecated_member_use) em arquivos legados do SDK permanecem não bloqueantes (--no-fatal-infos) enquanto as correções funcionais e de compilação são priorizadas.

Pontos de atenção para verificação contínua:

Garantir consistência entre status de parcelas (Pendente, Atrasado, Pago) e status_geral do tributo (Em Aberto, Quitado) após pagamentos e sincronizações.

Conferir campos opcionais/incompletos (telefone, validade_cnh) em cargas higienizadas/importadas.

Validar o comportamento de exportação PDF e compartilhamento em diferentes aparelhos Android.

4. De Onde Paramos

As alterações de vínculos (ação acessível sem vínculo ativo e confirmação ao encerrar), financeiro (confirmação ao marcar como pago, recarga imediata e seção de Relatórios com PDF, WhatsApp, E-mail e CSV) e correções em relatorio_service.dart foram estruturadas.

Próximo passo imediato: Atualizar os arquivos no repositório, acompanhar a execução no GitHub Actions (flutter analyze --no-fatal-infos e build do .apk) e testar os fluxos de vínculo, pagamento financeiro e geração/envio de relatórios.
---

## Histórico Consolidado de Atualizações

### Vínculos e Detalhes do Veículo (`VeiculoDetailScreen`)
* Correção do layout do cabeçalho da seção de motoristas vinculados com `Wrap` e truncamento seguro no título da `AppBar` (`maxLines: 1`, `overflow: TextOverflow.ellipsis`), evitando quebra vertical letra a letra ou estouro horizontal.
* Manutenção da ação de vincular motorista quando o veículo está `Ativo` (inclusive sem vínculo ativo no momento) e exigência de confirmação explícita (`AlertDialog`) ao encerrar/desfazer um vínculo ativo.

### Fluxo Financeiro e Relatórios (`FinanceiroScreen` e `RelatorioService`)
* Confirmação antes de marcar uma parcela como `Pago` ou desfazer o pagamento, com recarregamento imediato (`_carregar()`) dos cards de resumo (`Pago`, `A Pagar` e `Vencido`) e da lista de parcelas.
* Posicionamento da ação **Relatórios** ao lado do filtro `Licenciamento`, abrindo modal com filtro opcional por ano de exercício e geração de **Relatório Financeiro** e **Relatório de IPVA** (separado por motorista).
* Exportação em **PDF** e **CSV**, com compartilhamento via **WhatsApp** e **E-mail** (incluindo resumo e anexo PDF).

### Dashboard Interativo (`DashboardScreen`)
* Itens de **Próximos Vencimentos** clicáveis (`InkWell`) que abrem bottom sheet de detalhes com atualização de status/validade (marcar parcela pendente de tributo como `Pago` via `TributoRepository` ou atualizar data de CNH, toxicológico, vistoria ou tacógrafo via `showDatePicker`) e recarga imediata do dashboard.

### Detalhes e Status de Motoristas (`MotoristasScreen` e `MotoristaRepository`)
* Tela de detalhes do motorista (`_MotoristaDetalhePage`) em telas menores exibindo dados cadastrais, semáforo de validades, histórico de veículos, edição e alteração de status (`Ativo` / `Inativo`).
* Atualização de status centralizada em `MotoristaRepository.atualizar` (atualizando `updated_at` e `sync_status`), com aviso prévio caso o motorista possua vínculo ativo em veículo.
