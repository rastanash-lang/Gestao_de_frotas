Documento de Requisitos de Software (DRS) — Gestão de Frotas

1. Introdução e Objetivo

Aplicativo móvel nativo (Android .apk) desenvolvido em Flutter/Dart para substituir planilhas manuais (como controle de vistoria, vencimentos e tributos) por uma ferramenta centralizada, offline-first e responsiva para celular e tablet, operada exclusivamente pelo Gestor da Frota.

2. Escopo e Plataforma

Plataforma: Android (.apk) adaptado para telas de Celular (layout vertical, navegação inferior) e Tablet (layout mestre-detalhe / navegação lateral).

Operação Atual (MVP): Uso exclusivo do Gestor (100% local/offline no aparelho, sem necessidade de servidor ou login complexo).

Preparação para Expansão Futura (Roadmap): Estrutura de dados preparada para futura sincronização em nuvem e acesso restrito de consulta para motoristas.

3. Requisitos Funcionais (RF)

RF01 — Gestão de Veículos (CRUD)

Cadastrar, editar, visualizar, inativar e excluir veículos.

Campos obrigatórios: Placa (padrão antigo ou Mercosul, única), Modelo/Marca, Ano, Tipo (ex.: Caminhão, Utilitário, Passeio), Status (Ativo, Em Manutenção, Inativo).

Campos de vencimento do veículo: Data de validade do Tacógrafo e Data da última/próxima Vistoria.

Consulta e filtros: Permitir filtrar veículos por status e também por veículos com vínculo ativo (Vinculados), além de abrir os detalhes do veículo.

RF02 — Gestão de Motoristas (CRUD)

Cadastrar, editar, visualizar, inativar e excluir motoristas.

Campos obrigatórios: Nome completo, CPF (único, 11 dígitos numéricos, com máscara 000.000.000-00, limite estrito de 11 dígitos e preservação da posição do cursor durante a edição), Telefone/WhatsApp, Categoria da CNH, Data de vencimento da CNH, Data de vencimento do Exame Toxicológico e Status (Ativo, Inativo).

Visualização de detalhes: Permitir abrir os detalhes completos do motorista e seu histórico de vínculos a partir da listagem.

RF03 — Vínculo Veículo ↔ Motorista

Permitir vincular motoristas a veículos (suportando 1 titular ou múltiplos motoristas/rodízio por veículo).

Manter histórico simples de vínculos (data início e data fim) para rastreabilidade.

Disponibilizar ação visível para vincular motorista na tela de detalhes do veículo (quando o veículo estiver Ativo) e sinalizar no seletor de motoristas ativos quando o motorista tiver CNH vencida, exame toxicológico vencido (categorias C, D e E) ou vínculo ativo em outro veículo.

Regra de Bloqueio: O sistema deve impedir o vínculo ativo de um motorista caso sua CNH ou Exame Toxicológico esteja vencido na data atual (ou demais regras de bloqueio do VinculoRepository), exibindo alerta explicativo e mantendo o bloqueio definitivo no VinculoRepository.

RF04 — Controle Financeiro, Tributos e Relatórios (IPVA)

Permitir lançar tributos por veículo e ano-exercício (IPVA e Licenciamento).

Suportar lançamento em Cota Única ou Parcelado (ex.: IPVA Parcela 1, Parcela 2, Parcela 3...), cada qual com sua própria data de vencimento, valor (R$) e status (Pendente, Pago, Atrasado).

Permitir dar baixa rápida (marcar parcela/cota como Pago informando a data de pagamento).

Permitir gerar Relatórios Financeiros e Relatórios de IPVA (com filtro opcional por ano de exercício, separação/agrupamento por motorista via vínculo ativo ou último vínculo e exportação em .csv).

RF05 — Motor de Alertas (30, 15 e 7 dias) e Notificações

Calcular diariamente os dias restantes para vencimento de:

CNH (Motorista)

Exame Toxicológico (Motorista)

Tacógrafo (Veículo)

Vistoria (Veículo)

Parcelas/Cotas de IPVA e Licenciamento (Financeiro)

Classificar visualmente pelo Semáforo de Urgência:

Verde (Em dia): > 30 dias para vencer (ou Pago).

Amarelo (Atenção): entre 15 e 30 dias para vencer.

Vermelho (Urgente / Vencido): ≤ 7 dias para vencer ou já vencido.

Disparar notificações locais nativas no celular/tablet do gestor nos marcos de 30, 15 e 7 dias.

(Preparado para futuro) Estrutura pronta para disparo de mensagens/alertas aos motoristas em versões posteriores.

RF06 — Dashboard Executivo do Gestor

Tela inicial com resumo imediato e layout legível sem corte de cabeçalhos ou quebras estreitas:

Contadores por cor do semáforo (Urgentes/Vencidos, Atenção, Em dia).

Resumo financeiro do mês/ano (Total Pago vs. Total a Pagar de IPVA/Licenciamento) e totais de frota/motoristas.

Lista priorizada dos próximos vencimentos ordenados do mais urgente para o mais distante.

RF07 — Importação Inicial via CSV e Backup

Permitir importar planilhas .csv (padrão UTF-8 separado por ; ou ,) e arquivos .json para carga inicial rápida e restauração (veiculos, motoristas, vinculos, tributos, tributo_parcelas), com normalização de zeros à esquerda, validação de CPF/placa, validação transacional de chaves estrangeiras e reversão em erro.

Exibir relatório de linhas importadas com sucesso, atualizadas ou ignoradas por erro/duplicidade.

Permitir exportar backup completo dos dados (JSON) para segurança local.

4. Requisitos Não Funcionais (RNF)

RNF01 (Offline-First): Todas as operações de leitura, cadastro e cálculo devem funcionar 100% sem conexão com a internet usando banco local SQLite.

RNF02 (Responsividade Celular & Tablet): Interface adaptativa (Material 3) que ajusta navegação e colunas conforme o tamanho da tela (Smartphone retrato ou Tablet paisagem/retrato).

RNF03 (Extensibilidade Futura): O esquema do banco deve prever colunas de controle (id, created_at, updated_at, sync_status) para facilitar futura integração com nuvem (ex.: Supabase) e perfil de acesso do motorista.

RNF04 (Localização): Datas no formato DD/MM/AAAA e valores monetários em R$ 0,00.

5. Regras de Negócio Consolidadas

RN01: Não é permitido cadastrar dois veículos com a mesma Placa nem dois motoristas com o mesmo CPF.

RN02: Motorista com CNH ou Toxicológico vencido fica bloqueado para novos vínculos com veículos até que a data de validade seja renovada no cadastro.

RN03: Ao quitar todas as parcelas de um IPVA parcelado, o status geral daquele tributo no veículo passa automaticamente para Quitado.

RN04: Na importação CSV/JSON, registros duplicados não criam duplicatas indevidas; o gestor escolhe entre ignorar duplicados (ignoreDuplicates) ou atualizar os dados existentes (updateExisting), mantendo a normalização com zero à esquerda e a validação transacional de chaves estrangeiras.

6. Atualizações Registradas Nesta Etapa (2026-12-04)

Campo de CPF (motorista_form_screen.dart): Reforçado o requisito de máscara 000.000.000-00, limite estrito de 11 dígitos e preservação do cursor durante a edição.

Seletor e Ação de Vínculo de Motorista (veiculo_detail_screen.dart): Adicionada ação visível para vincular motorista em veículos ativos, aviso quando o veículo não está ativo e sinalização visual no seletor para CNH vencida, toxicológico vencido (categorias C, D e E) e vínculo ativo em outro veículo, preservando a validação/bloqueio definitivo em VinculoRepository.

Filtro Vinculados, Detalhes do Motorista e Dashboard (veiculos_screen.dart, motoristas_screen.dart, dashboard_screen.dart): Adicionado o filtro Vinculados na listagem de veículos, abertura de detalhes ao tocar no motorista e limpeza de layout nos cards/cabeçalho do Dashboard.

RN04 na Importação e Relatórios (csv_backup_service.dart, relatorio_service.dart, import_export_screen.dart): Consolidada a opção do gestor entre ignorar duplicados ou atualizar registros existentes e adicionada a seção Relatórios (Financeiro e IPVA separado por motorista com exportação CSV).
### Requisitos Atualizados — Confirmações, Atualização Financeira e Relatórios
* **RF-VINC-CONFIRMACAO:** O encerramento de um vínculo ativo deve exigir confirmação explícita do usuário antes de persistir a alteração no banco, e a opção de vincular motorista deve permanecer visível e acessível para veículos ativos sem vínculo.
* **RF-FIN-CONFIRMACAO-SYNC:** A alteração do status de pagamento de uma parcela deve solicitar confirmação prévia do usuário e atualizar imediatamente os indicadores do resumo financeiro e a listagem principal após a persistência.
* **RF-REL-FIN-IPVA-CANAL:** O módulo financeiro deve disponibilizar a geração de **Relatório Financeiro** e **Relatório de IPVA** (com separação por motorista e filtro opcional por ano), permitindo exportar em **PDF** ou **CSV** e enviar por **WhatsApp** ou **E-mail**.
