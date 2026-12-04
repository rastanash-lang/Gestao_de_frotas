Documento de Requisitos de Software (DRS) — Gestão de Frotas

1. Introdução e Objetivo

Aplicativo móvel nativo (Android .apk) desenvolvido em Flutter/Dart para substituir planilhas manuais por uma ferramenta centralizada, offline-first e responsiva para celular e tablet, operada pelo Gestor da Frota.

2. Escopo e Plataforma

Plataforma: Android (.apk) adaptado para telas de Celular (< 600dp) e Tablet (>= 600dp).

Operação Atual (MVP): Uso offline/local no aparelho com estrutura preparada para evolução futura (sincronização e perfis adicionais).

3. Requisitos Funcionais (RF)

RF01 — Gestão de Veículos (CRUD)

Cadastrar, editar, visualizar, inativar e excluir veículos com placa única, modelo/marca, ano, tipo, status (Ativo, Em Manutenção, Inativo), validade do Tacógrafo e Vistoria.

Permitir filtrar veículos por status e por veículos com vínculo ativo (Vinculados), além de abrir os detalhes do veículo.

RF02 — Gestão de Motoristas (CRUD)

Cadastrar, editar, visualizar, inativar e excluir motoristas com nome, CPF único (11 dígitos com máscara 000.000.000-00 e preservação do cursor), telefone, categoria da CNH, validade da CNH, validade do Exame Toxicológico e status (Ativo, Inativo).

Permitir abrir os detalhes completos do motorista e seu histórico de vínculos a partir da listagem.

RF03 — Vínculo Veículo ↔ Motorista

Vincular motoristas a veículos ativos e manter histórico de vínculos (data_inicio, data_fim, ativo).

Garantir que a opção de vincular motorista esteja visível e acessível quando o veículo estiver Ativo (inclusive quando não houver motorista vinculado no momento), exibindo aviso quando o veículo não estiver Ativo e sinalizando restrições no seletor.

Exigir confirmação explícita do usuário (AlertDialog) antes de encerrar/desfazer um vínculo ativo.

Bloquear vínculos inválidos no VinculoRepository (veículo não ativo, motorista inativo, CNH vencida, toxicológico vencido nas categorias C, D e E ou vínculo ativo conflitante).

RF04 — Controle Financeiro, Tributos e Relatórios

Lançar tributos (IPVA e Licenciamento) por veículo e ano-exercício em cota única ou parcelado, com controle de status (Pendente, Pago, Atrasado).

Exigir confirmação explícita do usuário ao marcar parcela como Pago ou desfazer pagamento, atualizando imediatamente a lista e os indicadores de resumo (Pago, A Pagar e Vencido) na tela do Financeiro.

Disponibilizar na seção Relatórios do Financeiro a geração de Relatório Financeiro e Relatório de IPVA (com filtro opcional por ano de exercício e separação por motorista via vínculo ativo ou último vínculo), com exportação em PDF e CSV e envio via WhatsApp e E-mail.

RF05 — Motor de Alertas (30, 15 e 7 dias) e Notificações

Calcular dias restantes para vencimento de CNH, Exame Toxicológico, Tacógrafo, Vistoria e Parcelas/Cotas, classificando pelo semáforo (Verde, Amarelo, Vermelho) e disparando notificações locais nativas.

RF06 — Dashboard Executivo do Gestor

Apresentar contadores por cor do semáforo, resumo financeiro, totais de frota/motoristas e próximos vencimentos com layout legível sem corte de cabeçalhos ou quebras estreitas.

RF07 — Importação Inicial via CSV e Backup

Importar arquivos .csv e .json com detecção automática, normalização de zeros à esquerda, validação transacional de chaves estrangeiras e política configurável de duplicados (ignoreDuplicates ou updateExisting), além de exportar e restaurar backup .json.

4. Requisitos Não Funcionais (RNF)

RNF01 (Offline-First): Operação local em SQLite sem dependência obrigatória de rede.

RNF02 (Responsividade Celular & Tablet): Adaptação de navegação e layout conforme largura de tela.

RNF03 (Extensibilidade Futura): Presença de id, created_at, updated_at e sync_status nas entidades.

RNF04 (Localização): Datas em DD/MM/AAAA e valores em R$ 0,00.

5. Regras de Negócio Consolidadas

RN01: Unicidade de Placa em veículos e de CPF em motoristas.

RN02: Bloqueio de vínculo para motorista com CNH ou Toxicológico vencido (ou demais restrições do VinculoRepository).

RN03: Atualização automática do status geral do tributo quando todas as parcelas forem quitadas.

RN04: Tratamento de duplicados na importação conforme a política escolhida (Ignorar duplicados ou Atualizar existentes), com validação transacional.

---

## Histórico Consolidado de Requisitos

* **RF-UX-VINC-LAYOUT:** A tela de detalhes do veículo deve manter o título e o cabeçalho de vínculos legíveis sem quebra letra a letra e exigir confirmação explícita antes de encerrar um vínculo ativo.
* **RF-FIN-REL-ACESSO:** O módulo financeiro deve disponibilizar **Relatórios** na barra de filtros (ao lado de `Licenciamento`), permitindo gerar relatórios financeiro e de IPVA (agrupado por motorista), exportar em PDF/CSV e compartilhar por WhatsApp ou E-mail, além de confirmar alterações de pagamento e atualizar a tela imediatamente.
* **RF-DASH-ALERTA-ACAO:** Os itens de **Próximos Vencimentos** no Dashboard devem ser clicáveis, exibindo detalhes e permitindo atualizar status/validade com recarga imediata do resumo.
* **RF-MOT-DETALHE-STATUS:** A tela de motoristas deve permitir acessar os detalhes do motorista e alterar seu status (`Ativo` / `Inativo`) por meio de `MotoristaRepository`, exibindo aviso quando houver vínculo ativo.
