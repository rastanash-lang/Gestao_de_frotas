Documentação do Projeto — Gestão de Frotas

Última atualização: 2026-12-03

Status atual: Importação inteligente (CSV / JSON) implementada para as demais tabelas (vinculos, tributos, tributo_parcelas, além de veiculos e motoristas), backup e restauração JSON adicionados, tela de Configurações organizada por seções com botão de engrenagem no AdaptiveScaffold, e flutter analyze --no-fatal-infos sem warnings bloqueantes.

1. O Que Já Foi Feito e Está Funcional

1.1. Higienização e Geração de Dados Iniciais

Foram processados os dados de origem da frota (veiculos.csv, motoristas.csv, vinculos.csv, tributos.csv, tributo_parcelas.csv e import_gestao_frotas_atualizado.sql).

Foram gerados os arquivos de saída padronizados com UUIDs, datas ISO-8601 (YYYY-MM-DD) e sync_status = 0:

output/import_por_tabela.json (contendo veiculos, motoristas, vinculos, tributos e tributo_parcelas).

output/veiculos_limpo.csv (149 registros).

output/motoristas_limpo.csv (123 registros).

output/vinculos_limpo.csv (141 registros).

output/tributos_limpo.csv (18 registros).

output/tributo_parcelas_limpo.csv (18 registros).

1.2. Importação de Veículos e Motoristas

Corrigidos os problemas iniciais de seleção de arquivo e leitura de colunas com UUID (id), permitindo importar veículos e motoristas via CSV sem falhas de validação posicional.

Adicionado suporte a ignorarDuplicadoPorId nos repositórios de veículos e motoristas.

1.3. Importação Inteligente, Backup/Restauração JSON e Tela de Configurações

Arquivos atualizados nesta etapa:

lib/core/services/csv_backup_service.dart:

Implementado importarArquivoInteligente() que identifica automaticamente o tipo de arquivo/tabela (vinculos, tributos, tributo_parcelas, veiculos, motoristas ou JSON unificado/backup) e executa a inserção em transação (db.transaction) com validação de chaves estrangeiras (veiculo_id, motorista_id, tributo_id) e prevenção de duplicidades (ConflictAlgorithm.ignore).

Implementado restaurarBackupJson() para selecionar e restaurar arquivos .json respeitando a ordem de dependências (veiculos -> motoristas -> vinculos -> tributos -> tributo_parcelas).

Removido o import não utilizado de package:flutter/foundation.dart.

lib/presentation/screens/config/import_export_screen.dart:

Reestruturada como tela de Configurações dividida por seções: Backup e Importação de Dados (com ações de Fazer Backup (.json), Restaurar Backup (.json) e Importação Inteligente), além das seções reservadas para Alertas e Notificações e Sistema e Sincronização.

lib/presentation/widgets/adaptive_scaffold.dart:

Ícone de ação atualizado para engrenagem de configurações (Icons.settings / tooltip 'Configurações') e prevenção de quebra de linha no título da AppBar.

lib/main.dart:

Título da AppBar fixado como 'Gestão de Frotas' (removendo o sufixo '• <aba>').

2. De Onde Paramos (Ponto de Retomada)

Código e análise estática: flutter analyze --no-fatal-infos sem warnings bloqueantes após remoção do import não utilizado em csv_backup_service.dart.

Próximos passos imediatos:

Testar na prática a Importação Inteligente com os arquivos de vinculos, tributos e tributo_parcelas (e/ou import_por_tabela.json), verificando chaves estrangeiras e o relatório de importados/duplicados/erros.

Testar o fluxo completo de Exportar Backup (.json) e Restaurar Backup (.json) no dispositivo/emulador.

Validar os demais fluxos do app (Dashboard, Vínculos, Financeiro/Tributos, notificações locais de 30/15/7 dias e build .apk via GitHub Actions).

3. Como Retomar em um Novo Chat

Em uma nova conversa, você pode anexar ou citar:

skill.md (habilidade de memória e atualização contínua de documentação)

documentacao.md (estado atual, o que funciona e de onde paramos)
# Documentação Operacional — Gestão de Frotas

## Estado Atual e Alterações da Sessão
- **Status da compilação:** Alterações aplicadas localmente pelo usuário; aguardando resultado da compilação para validação final.
- **Arquivos tocados / gerados na sessão:**
  1. `lib/presentation/screens/motoristas/motorista_form_screen.dart` — Adicionado `_CpfInputFormatter` com máscara `000.000.000-00`, limite estrito de 11 dígitos e preservação da posição do cursor, mantendo `Validators.formatarCpf`, `Validators.limparCpf` e `Validators.validarCpf`.
  2. `lib/presentation/screens/veiculos/veiculo_detail_screen.dart` — Sinalização no seletor de motoristas ativos para CNH vencida, toxicológico vencido (categorias C, D e E) e vínculo ativo em outro veículo, mantendo a validação/bloqueio definitivo em `VinculoRepository.criarVinculo`.
  3. `lib/core/services/csv_backup_service.dart` — Adicionada estrutura para política de duplicados (RN04: ignorar duplicados vs. atualizar existentes), normalização com zero à esquerda e validação transacional de chaves estrangeiras (FK).
  4. `lib/presentation/screens/config/import_export_screen.dart` — Adicionado controle para o gestor escolher entre ignorar duplicados e atualizar registros existentes na importação (RN04).

## De Onde Paramos
- Aguardando o resultado da compilação das alterações aplicadas.
- Próximo passo imediato: validar a compilação (`flutter analyze` / build) e ajustar eventuais diferenças de assinatura/integração com os arquivos originais do repositório (especialmente `csv_backup_service.dart` e `import_export_screen.dart`).

arquitetura.md (stack, modelo SQLite, telas e convenções de código)

DRS.md (se aplicável ao requisito ou regra de negócio que será alterada/adicionada)

# Documentação Operacional e Memória do Projeto — Gestão de Frotas (`documentacao.md`)

Última atualização: 2026-12-04

## 1. Visão Geral do Estado Atual
O aplicativo **Gestão de Frotas** é um sistema offline-first em Flutter/Dart (Material 3) com banco SQLite local (`PRAGMA foreign_keys = ON` e 5 tabelas: `veiculos`, `motoristas`, `vinculos`, `tributos`, `tributo_parcelas`), navegação responsiva entre celular (`< 600dp`) e tablet (`>= 600dp`), tela de Configurações com acesso via `Icons.settings` na `AppBar` e recarga de abas via `_versaoRecarga`.

## 2. Alterações Implementadas / Geradas na Sessão
- **`lib/presentation/screens/motoristas/motorista_form_screen.dart`**:
  - Adicionado `_CpfInputFormatter` (`TextInputFormatter`) com máscara `000.000.000-00`, `maxLength: 14` (sem contador visual), limite estrito de **11 dígitos** (bloqueando digitação ou colagem além de 11 números) e preservação da posição do cursor conforme a contagem de dígitos anteriores ao cursor.
  - Mantidas as integrações com `Validators.formatarCpf`, `Validators.limparCpf` e `Validators.validarCpf`.
- **`lib/presentation/screens/veiculos/veiculo_detail_screen.dart`**:
  - Adicionados `_montarItensSeletor` e `_MotoristaSeletorItem` para sinalizar no seletor de motoristas ativos restrições de **CNH vencida**, **exame toxicológico vencido** (categorias `C`, `D` e `E`) ou **vínculo ativo em outro veículo**, exibindo alerta visual no diálogo.
  - Mantida a validação e o bloqueio definitivo em `VinculoRepository` (`_vinculoRepo.criarVinculo(...)`).
- **`lib/core/services/csv_backup_service.dart` e `lib/presentation/screens/config/import_export_screen.dart` (RN04)**:
  - Estruturada a opção para o gestor escolher entre **ignorar duplicados** (`ImportDuplicatePolicy.ignoreDuplicates`) ou **atualizar registros existentes** (`ImportDuplicatePolicy.updateExisting`) na importação.
  - Mantida a normalização com zero à esquerda (`normalizeCpf` / `normalizeLeadingZero`) e a validação transacional de chaves estrangeiras dentro de transação com reversão em caso de falha.

## 3. Status de Funcionamento, Compilação e Pendências
- **Compilação:** Alterações aplicadas pelo usuário; compilação em andamento / aguardando retorno de eventuais erros de tipo, assinatura ou integração.
- **Integração com códigos originais:** Como os trechos originais completos de `csv_backup_service.dart` e `import_export_screen.dart` não haviam sido colados antes da geração, pode ser necessário ajustar nomes exatos de métodos/tabelas/colunas do repositório e conferir o método de consulta de vínculos ativos por motorista no `VinculoRepository` (`listarAtivosDoMotorista`).
- **Pontos da auditoria ainda em aberto para evolução:**
  - Alinhar schema SQLite (`NOT NULL` em `telefone` e `validade_cnh`) com cargas higienizadas/incompletas.
  - Avaliar recorte de período/filtros em `TributoRepository.obterResumo()`.
  - Avaliar aviso visual explícito ao selecionar datas de vencimento nos formulários/lançamentos.
  - Correção de compilação registrada: Corrigido lib/presentation/screens/veiculos/veiculo_detail_screen.dart (que havia ficado com código de ImportDuplicatePolicy / RadioListTile) para restaurar a tela de detalhes do veículo com o seletor de motoristas ativos sinalizando restrições e bloqueio via VinculoRepository.

Próximo passo imediato: Rodar novamente a análise/compilação (flutter analyze / build) e verificar se lib/presentation/screens/veiculos/veiculos_screen.dart compila sem o erro na linha 83.
Alinhamento com VinculoRepository: VeiculoDetailScreen agora usa listarHistoricoDoMotorista(m.id) (filtrando v.isAtivo && v.veiculoId != veiculoAtual.id e lendo placaVeiculo/modeloVeiculo), além de DateHelper.estaVencido e motorista.exigeToxicologico, mantendo o bloqueio oficial em VinculoRepository.criarVinculo.

Próximo passo imediato: Rodar flutter analyze --no-fatal-infos e confirmar que não há mais erros de compilação.
Varredura P0 executada: Concluída a varredura de navegação e buracos de fluxo (escopo P0, sem alterações diretas destrutivas)

## 4. De Onde Paramos
- As alterações geradas foram aplicadas no projeto e a compilação está sendo verificada.
- **Próximo passo imediato:** conferir o resultado da compilação; caso ocorra algum erro de compilação ou diferença de assinatura/integração com os arquivos originais, colar aqui para correção no arquivo completo e nova sincronização dos arquivos `.md`.
