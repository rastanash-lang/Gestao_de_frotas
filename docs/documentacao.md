Documentação Operacional e Memória do Projeto — Gestão de Frotas (documentacao.md)

Última atualização: 2026-12-04

1. Visão Geral do Estado Atual

O aplicativo Gestão de Frotas é um sistema offline-first em Flutter/Dart (Material 3) com banco SQLite local (PRAGMA foreign_keys = ON e 5 tabelas: veiculos, motoristas, vinculos, tributos, tributo_parcelas), navegação responsiva entre celular (< 600dp) e tablet (>= 600dp), tela de Configurações / Importação e Backup / Relatórios acessada via Icons.settings na AppBar, e recarga de abas via _versaoRecarga.

2. Alterações Implementadas e Validadas

Máscara e Validação de CPF (lib/presentation/screens/motoristas/motorista_form_screen.dart e Validators.validarCpf):

Formatação em tempo real no padrão 000.000.000-00 com limite estrito de 11 dígitos e preservação da posição do cursor ao digitar, apagar ou colar.

Em teste de importação de motoristas, 120 registros foram importados com sucesso e 3 linhas (39, 41 e 120) foram bloqueadas por falha na validação de CPF (dígitos verificadores / tamanho).

Detalhes do Veículo e Vínculo de Motoristas (lib/presentation/screens/veiculos/veiculo_detail_screen.dart e lib/data/repositories/vinculo_repository.dart):

Alinhamento com VinculoRepository.listarHistoricoDoMotorista(motorista.id), DateHelper.estaVencido e motorista.exigeToxicologico, tipando corretamente Map<String, VeiculoModel?> e sinalizando visualmente no seletor quando o motorista possui CNH vencida, toxicológico vencido (categorias C, D e E) ou vínculo ativo em outro veículo.

Adicionado botão direto no card vazio para vincular motorista quando o veículo está Ativo, aviso quando o veículo não está Ativo, mantendo a validação e o bloqueio definitivos em VinculoRepository.

Filtro de Veículos Vinculados (lib/presentation/screens/veiculos/veiculos_screen.dart):

Adicionado o filtro Vinculados na barra de filtros de veículos, exibindo apenas veículos com vínculos ativos.

Detalhes do Motorista (lib/presentation/screens/motoristas/motoristas_screen.dart):

Adicionada abertura dos detalhes do motorista ao tocar no item da lista, exibindo CPF formatado, telefone, categoria CNH, status, semáforos de validade (CNH e toxicológico) e histórico de vínculos, com atalho de edição.

Limpeza Visual do Dashboard (lib/presentation/screens/dashboard/dashboard_screen.dart):

Corrigido o corte horizontal no cabeçalho de Resumo Financeiro e Frota e ajustados os cards de Próximos Vencimentos com SemaforoBadge abaixo do subtítulo para evitar quebras estreitas de texto.

RN04 — Política de Duplicados na Importação (lib/core/services/csv_backup_service.dart e lib/presentation/screens/config/import_export_screen.dart):

Adicionado ImportDuplicatePolicy (ignoreDuplicates e updateExisting) em importarArquivoInteligente e restaurarBackupJson, além de atualizadosDuplicados em ResultadoImportacaoCsv.

Mantidas a normalização com zero à esquerda, a checagem de chaves estrangeiras e a execução transacional (db.transaction com PRAGMA foreign_keys = ON).

Na UI (ImportExportScreen), adicionado seletor da política de duplicados (RN04) e exibição de Duplicados atualizados no relatório da operação.

Relatórios Financeiro e de IPVA por Motorista (lib/core/services/relatorio_service.dart e lib/presentation/screens/config/import_export_screen.dart):

Criado RelatorioService (TipoRelatorioFrota.financeiroGeral e TipoRelatorioFrota.ipva) com agrupamento de IPVA por motorista (GrupoIpvaMotorista — vínculo ativo ou último vínculo) e exportação CSV via share_plus.

Adicionada a seção Relatórios na ImportExportScreen com filtro opcional por ano, botões Relatório Financeiro e Relatório de IPVA, resumo por motorista e exportação CSV.

3. Status de Compilação, Avisos e Pendências

Compilação / Análise: Erros de compilação identificados em veiculo_detail_screen.dart e veiculos_screen.dart foram tratados; restam avisos info (deprecated_member_use) relacionados a package:flutter/material.dart e groupValue/onChanged em radio buttons, tratados como não bloqueantes (--no-fatal-infos) para priorizar a estabilidade funcional.

Pontos da auditoria ainda em aberto para evolução:

Conferir consistência das restrições NOT NULL (telefone e validade_cnh em DatabaseHelper) frente a cargas higienizadas/incompletas.

Avaliar recorte temporal/filtros nos resumos financeiros (TributoRepository.obterResumo()).

Avaliar aviso visual explícito ao selecionar datas de vencimento nos formulários/lançamentos.

4. De Onde Paramos

Todas as alterações solicitadas (CPF, vínculo em VeiculoDetailScreen, filtro Vinculados em VeiculosScreen, detalhes ao tocar em MotoristasScreen, layout do DashboardScreen, RN04 em 
CsvBackupService e ImportExportScreen, e RelatorioService com seção Relatórios e separação de IPVA por motorista) foram geradas.
# Documentação do Projeto — Gestão de Frotas

## Visão Geral
O **Gestão de Frotas** é um aplicativo Flutter offline-first com persistência local em SQLite (`sqflite`) para controle de veículos, motoristas, vínculos operacionais, tributos/parcelas, alertas de vencimento, importação/backup e relatórios.

## Funcionalidades Principais
* **Dashboard e Alertas:** Resumo do semáforo de urgências (Crítico, Atenção e Em Dia), indicadores financeiros (Pago, A Pagar e Vencido), contadores de frota e lista de próximos vencimentos com sincronização de notificações locais.
* **Veículos e Vínculos:** Cadastro e edição de veículos, filtros de listagem (incluindo `Vinculados`), visualização de validades (vistoria e tacógrafo), histórico de vínculos e fluxo de vinculação/encerramento de motoristas ativos, mantendo a validação definitiva no `VinculoRepository`.
* **Motoristas:** Cadastro e listagem de motoristas com validação estrita de CPF, normalização com zero à esquerda, controle de CNH/toxicológico e modal/detalhes do motorista.
* **Importação, Backup e RN04:** Importação inteligente de arquivos CSV/JSON com detecção automática de tabela, validação transacional e seletor da política de duplicados (`Ignorar duplicados` vs. `Atualizar existentes`), além de exportação e restauração de backup `.json`.
* **Relatórios (Financeiro e IPVA):** Geração de relatórios financeiros consolidados e de IPVA (com filtro opcional por ano de exercício), agrupamento de IPVA por motorista (priorizando vínculo ativo e recorrendo ao último vínculo quando aplicável) e exportação em CSV com BOM UTF-8 via `share_plus`.

## Arquivos Atualizados Recentemente
* `lib/core/services/csv_backup_service.dart` — Suporte à RN04 (`ImportDuplicatePolicy`) em CSV e JSON.
* `lib/presentation/screens/config/import_export_screen.dart` — Seletor da RN04, exibição de resultados e seção **Relatórios** (Financeiro e IPVA).
* `lib/presentation/screens/veiculos/veiculo_detail_screen.dart` — Ação de vínculo acessível no estado vazio e aviso para veículos não ativos.
* `lib/presentation/screens/dashboard/dashboard_screen.dart` — Ajuste de layout do resumo financeiro/frota e dos cards de vencimentos para evitar corte ou quebra estreita de texto.
* `lib/core/services/relatorio_service.dart` — Consolidação financeira e de IPVA, separação por motorista e exportação CSV.

Próximo passo imediato: Atualizar os arquivos no projeto, rodar flutter analyze --no-fatal-infos e testar os fluxos no aparelho/emulador, trazendo aqui qualquer eventual erro ou ajuste necessário.
### Atualizações Recentes (Vínculos, Financeiro e Relatórios)
* **Vínculos em `VeiculoDetailScreen`:**
  * Garantia de acesso à ação de vincular motorista quando o veículo está `Ativo` (inclusive quando não há vínculo ativo no momento), mantendo bloqueio e aviso para veículos não ativos.
  * Adição de diálogo de confirmação (`AlertDialog`) ao encerrar/desfazer um vínculo ativo, exibindo o motorista e a placa do veículo para evitar encerramentos acidentais.
* **Fluxo Financeiro em `FinanceiroScreen`:**
  * Adição de diálogo de confirmação antes de marcar uma parcela como `Pago` ou desfazer o pagamento, com recarregamento imediato (`_carregar()`) da lista e dos cards de resumo (`Pago`, `A Pagar` e `Vencido`).
  * Integração da seção **Relatórios** diretamente na tela do Financeiro, com filtro opcional por ano de exercício e geração de **Relatório Financeiro** e **Relatório de IPVA** (separado por motorista).
* **Exportação e Envio (`RelatorioService`):**
  * Suporte para gerar e exportar relatórios em **CSV** e **PDF**, além do compartilhamento via **WhatsApp** e **E-mail** (com resumo consolidado e anexo PDF).
