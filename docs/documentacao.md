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
# MANUAL TÉCNICO E DE OPERAÇÃO — GESTÃO DE FROTAS

## 1. Guia Rápido de Uso

### 1.1. Dashboard (Tela Inicial)
- Apresenta o resumo quantitativo da frota ativa, motoristas regulares, compromissos financeiros em aberto e a lista de **Próximos Vencimentos** (CNH, Exame Toxicológico, Tacógrafo, Vistoria e Parcelas de Tributos).
- Ao retornar de qualquer cadastro ou alteração na tela de Configurações, os indicadores são recalculados automaticamente.

### 1.2. Cadastro de Motorista com QR Code da CNH
1. Acesse a aba **Motoristas** e toque em **Novo Motorista** (ou edite um motorista existente).
2. Toque no botão **Escanear QR Code da CNH** no topo do formulário.
3. Aponte a câmera para o QR Code localizado no verso da CNH física ou no PDF exportado do aplicativo Carteira Digital de Trânsito (CDT). Use o ícone de lanterna no canto superior direito em ambientes escuros.
4. O sistema preencherá automaticamente **CPF** (já formatado), **Nome**, **Categoria** e **Validade da CNH**.
5. Confira os dados, preencha o telefone/WhatsApp e a validade do Exame Toxicológico (quando exigido pela categoria) e toque em **Salvar Motorista**.

### 1.3. Parâmetros de Conformidade (Menu Configurações -> Ícone Engrenagem)
Na parte superior da tela **Configurações e Backup**, o cartão **Parâmetros de Conformidade** permite ajustar as regras operacionais da empresa:
- **Alerta Amarelo (dias):** Define com quantos dias de antecedência um documento entra em estado de atenção.
- **Alerta Crítico (dias):** Define a janela de urgência máxima antes do vencimento.
- **Tolerância após vencimento CNH (dias):** Define quantos dias após o vencimento da CNH o motorista ainda pode operar (`0` = vence no dia; `30` = prazo legal de renovação).
- **Categorias que exigem Exame Toxicológico:** Selecione os chips (`A`, `B`, `C`, `D`, `E`) para determinar quais categorias tornam o exame obrigatório no cadastro e na auditoria.
- **Bloquear vínculo com documento vencido:** Quando ativado, impede vincular motoristas irregulares a veículos.
- Toque em **Salvar Parâmetros** para gravar no SQLite e atualizar a memória do aplicativo.

### 1.4. Importação CSV e Backup JSON
- **Importação Inteligente:** Selecione qualquer arquivo `.csv` estruturado (Veículos, Motoristas, Vínculos, Tributos ou Parcelas). Escolha entre *Ignorar duplicados* ou *Atualizar existentes* antes de importar.
- **Backup e Restauração:** Gere um arquivo `.json` com todas as tabelas para guardar em nuvem/WhatsApp ou restaure os dados em um novo aparelho.

## 2. Manutenção e Build no GitHub Actions

### 2.1. Dependências Principais (`pubspec.yaml`)
- `sqflite` & `path`: Banco de dados relacional local.
- `mobile_scanner: ^6.0.2`: Leitura de QR Code via câmera nativa.
- `flutter_local_notifications`: Alertas locais agendados.
- `intl`: Formatação de datas e moedas em `pt_BR`.

### 2.2. Configuração Automática Android (`scripts/config_android.py`)
Sempre que uma nova permissão nativa ou ajuste de Gradle for necessário:
1. Edite `scripts/config_android.py` (nunca crie a pasta `android/` manualmente no repositório).
2. Permissões atualmente injetadas automaticamente no `AndroidManifest.xml`:
   - `android.permission.CAMERA`
   - `android.permission.POST_NOTIFICATIONS`
   - `android.permission.SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`
   - `android.permission.RECEIVE_BOOT_COMPLETED` / `VIBRATE`
   - # MANUAL TÉCNICO E DE OPERAÇÃO — GESTÃO DE FROTAS

## 1. Guia Rápido de Uso

### 1.1. Dashboard (Tela Inicial)
- Apresenta o resumo quantitativo da frota ativa, motoristas regulares, compromissos financeiros em aberto e a lista de **Próximos Vencimentos** (CNH, Exame Toxicológico, Tacógrafo, Vistoria e Parcelas de Tributos).
- Ao retornar de qualquer cadastro ou alteração na tela de Configurações, os indicadores são recalculados automaticamente.

### 1.2. Cadastro de Motorista com QR Code da CNH
1. Acesse a aba **Motoristas** e toque em **Novo Motorista** (ou edite um motorista existente).
2. Toque no botão **Escanear QR Code da CNH** no topo do formulário.
3. Posicione a câmera a cerca de **20 cm** do QR Code no verso da CNH física (ou no PDF da Carteira Digital de Trânsito - CDT) e utilize a **barra de zoom** na parte inferior para enquadrar e focar os pontos do código com nitidez.
   - A tela permanecerá acesa automaticamente durante toda a leitura.
   - Caso necessário, utilize os botões superiores para acionar a **lanterna**, **alternar câmera** ou **inverter a imagem (180°)**.
4. Assim que o aparelho vibrar confirmando a leitura, o formulário será preenchido automaticamente com **CPF**, **Nome**, **Categoria** e **Validade da CNH**.
5. Confira os dados, informe o telefone/WhatsApp e a validade do Exame Toxicológico (quando exigido pela categoria) e toque em **Salvar Motorista**.

### 1.3. Parâmetros de Conformidade (Menu Configurações -> Ícone Engrenagem)
Na parte superior da tela **Configurações e Backup**, o cartão **Parâmetros de Conformidade** permite ajustar as regras operacionais da empresa:
- **Alerta Amarelo (dias):** Define com quantos dias de antecedência um documento entra em estado de atenção.
- **Alerta Crítico (dias):** Define a janela de urgência máxima antes do vencimento.
- **Tolerância após vencimento CNH (dias):** Define quantos dias após o vencimento da CNH o motorista ainda pode operar (`0` = vence no dia; `30` = prazo legal de renovação).
- **Categorias que exigem Exame Toxicológico:** Selecione os chips (`A`, `B`, `C`, `D`, `E`) para determinar quais categorias tornam o exame obrigatório no cadastro e na auditoria.
- **Bloquear vínculo com documento vencido:** Quando ativado, impede vincular motoristas irregulares a veículos.
- Toque em **Salvar Parâmetros** para gravar no SQLite e atualizar a memória do aplicativo.

### 1.4. Importação CSV e Backup JSON
- **Importação Inteligente:** Selecione qualquer arquivo `.csv` estruturado (Veículos, Motoristas, Vínculos, Tributos ou Parcelas). Escolha entre *Ignorar duplicados* ou *Atualizar existentes* antes de importar.
- **Backup e Restauração:** Gere um arquivo `.json` com todas as tabelas para guardar em nuvem/WhatsApp ou restaure os dados em um novo aparelho.

## 2. Manutenção e Build no GitHub Actions

### 2.1. Configuração Automática Android (`scripts/config_android.py`)
Sempre que uma nova permissão nativa, dependência Maven ou regra ProGuard for necessária:
1. Edite `scripts/config_android.py` (nunca crie a pasta `android/` manualmente no repositório).
2. Recursos configurados automaticamente pelo script:
   - Permissões no `AndroidManifest.xml`: `CAMERA`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED` e `VIBRATE`.
   - Dependência empacotada do leitor de código de barras (`com.google.mlkit:barcode-scanning:17.3.0`) para leitura 100% offline.
   - Arquivo `android/app/proguard-rules.pro` para preservar classes do MLKit, CameraX e `mobile_scanner` na compilação `--release`.
   - # MANUAL TÉCNICO E DE OPERAÇÃO — GESTÃO DE FROTAS

## 1. Guia Rápido de Uso

### 1.1. Dashboard (Tela Inicial)
- Apresenta os cartões de urgência (**Crítico**, **Atenção**, **Em Dia**), o **Resumo Financeiro e Frota** e a lista de **Próximos Vencimentos**.
- **Filtro rápido por categoria:** Utilize os botões horizontais logo acima da lista (**Todos**, **Tacógrafo**, **Vistoria**, **Toxicológico**, **CNH**, **Tributos**) para isolar apenas o tipo de vencimento desejado (ex.: selecionar *Vistoria* exibe somente os veículos com vistoria pendente).
- Ao tocar em qualquer item da lista, abre-se o painel de ação rápida para atualizar a data de validade ou dar baixa na parcela.

### 1.2. Cadastro de Motorista com Leitura da CNH (OCR)
1. Acesse a aba **Motoristas** e toque em **Novo Motorista** (ou edite um motorista existente).
2. No cartão superior **Preenchimento Rápido pela Frente da CNH (OCR)**:
   - Toque em **Fotografar CNH** para abrir a câmera do tablet/celular e tirar uma foto nítida da frente da CNH aberta (evitando reflexo direto no plástico); ou
   - Toque em **Galeria / Print CDT** para importar uma foto já salva ou um print da Carteira Digital de Trânsito (CDT).
3. O sistema extrai automaticamente **Nome**, **CPF**, **Categoria** e **Validade da CNH** sem precisar de internet.
4. Confira os campos preenchidos, informe o telefone/WhatsApp e a validade do Exame Toxicológico (quando exigido pela categoria) e toque em **Salvar Motorista**.

### 1.3. Financeiro e Relatórios
- Filtre parcelas por status (*Todos*, *Pendente*, *Atrasado*, *Pago*), por tipo (*IPVA*, *Licenciamento*) ou pela placa/modelo do veículo.
- Toque no botão **Relatórios** para gerar consolidados financeiros ou de IPVA por motorista (com filtro opcional de ano de exercício) e exportar em **PDF**, **WhatsApp** ou **E-mail**.

### 1.4. Parâmetros de Conformidade (Menu Configurações -> Ícone Engrenagem)
Na parte superior da tela **Configurações e Backup**, o cartão **Parâmetros de Conformidade** permite ajustar as regras operacionais da empresa:
- **Alerta Amarelo (dias):** Define com quantos dias de antecedência um documento entra em estado de atenção.
- **Alerta Crítico (dias):** Define a janela de urgência máxima antes do vencimento.
- **Tolerância após vencimento CNH (dias):** Define quantos dias após o vencimento da CNH o motorista ainda pode operar (`0` = vence no dia; `30` = prazo legal de renovação).
- **Categorias que exigem Exame Toxicológico:** Selecione os chips (`A`, `B`, `C`, `D`, `E`) para determinar quais categorias tornam o exame obrigatório no cadastro e na auditoria.
- **Bloquear vínculo com documento vencido:** Quando ativado, impede vincular motoristas irregulares a veículos.
- Toque em **Salvar Parâmetros** para gravar no SQLite e atualizar a memória do aplicativo.

### 1.5. Importação CSV e Backup JSON
- **Importação Inteligente:** Selecione qualquer arquivo `.csv` estruturado (Veículos, Motoristas, Vínculos, Tributos ou Parcelas). Escolha entre *Ignorar duplicados* ou *Atualizar existentes* antes de importar.
- **Backup e Restauração:** Gere um arquivo `.json` com todas as tabelas para guardar em nuvem ou restaure os dados em um novo aparelho.

## 2. Manutenção e Build no GitHub Actions

### 2.1. Configuração Automática Android (`scripts/config_android.py`)
Sempre que uma nova permissão nativa, dependência Maven ou regra ProGuard for necessária:
1. Edite `scripts/config_android.py` (nunca crie a pasta `android/` manualmente no repositório).
2. Recursos configurados automaticamente pelo script:
   - Permissões no `AndroidManifest.xml`: `CAMERA`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED` e `VIBRATE`.
   - Dependência empacotada do OCR latino do MLKit (`com.google.mlkit:text-recognition:16.0.1`) para leitura 100% offline.
   - Arquivo `android/app/proguard-rules.pro` e desabilitação de `checkReleaseBuilds` no Lint para garantir estabilidade do build `--release` no GitHub Actions.
* Tela de detalhes do motorista (`_MotoristaDetalhePage`) em telas menores exibindo dados cadastrais, semáforo de validades, histórico de veículos, edição e alteração de status (`Ativo` / `Inativo`).
* Atualização de status centralizada em `MotoristaRepository.atualizar` (atualizando `updated_at` e `sync_status`), com aviso prévio caso o motorista possua vínculo ativo em veículo.
* MANUAL TÉCNICO E DE OPERAÇÃO — GESTÃO DE FROTAS

1. Guia Rápido de Uso

1.1. Dashboard (Tela Inicial)

Apresenta os cartões de urgência (Crítico, Atenção, Em Dia), o Resumo Financeiro e Frota e a lista de Próximos Vencimentos.

Filtro rápido por categoria: Utilize os botões horizontais logo acima da lista (Todos, Tacógrafo, Vistoria, Toxicológico, CNH, Tributos) para isolar apenas o tipo de vencimento desejado (ex.: selecionar Vistoria exibe somente os veículos com vistoria pendente).

Ao tocar em qualquer item da lista, abre-se o painel de ação rápida para atualizar a data de validade ou dar baixa na parcela.

1.2. Gestão de Veículos

Na aba Veículos, filtre a frota por Status (Todos, Ativo, Em Manutenção, Inativo) ou por Categoria (PASSAGEIRO ONIBUS, MISTO CAMIONETA, PASSAGEIRO MICROONIBUS, PAS/MICROONIB, PAS/ONIBUS, RESERVA).

Cada veículo exibe placa, modelo, categoria, ano de fabricação com anos de uso calculados automaticamente, capacidade de passageiros (CAP), valor venal (R$) e estado/UF de emplacamento.

No tablet de 11 polegadas, ao tocar em um veículo na coluna esquerda, os dados completos e o botão de gerenciamento de vínculos aparecem no painel lateral direito.

1.3. Cadastro de Motorista com Leitura da CNH (OCR)

Acesse a aba Motoristas e toque em Novo Motorista (ou edite um motorista existente).

No cartão superior Preenchimento Rápido pela Frente da CNH (OCR):

Toque em Fotografar CNH para abrir a câmera do tablet/celular e tirar uma foto nítida da frente da CNH aberta (evitando reflexo direto no plástico); ou

Toque em Galeria / Print CDT para importar uma foto já salva ou um print da Carteira Digital de Trânsito (CDT).

O sistema extrai automaticamente Nome, CPF, Categoria e Validade da CNH sem precisar de internet.

Confira os campos preenchidos, informe o telefone/WhatsApp e a validade do Exame Toxicológico (quando exigido pela categoria) e toque em Salvar Motorista.

1.4. Financeiro e Relatórios

Filtre parcelas por status (Todos, Pendente, Atrasado, Pago), por tipo (IPVA, Licenciamento) ou pela placa/modelo do veículo.

Toque no botão Relatórios para gerar consolidados financeiros ou de IPVA por motorista (com filtro opcional de ano de exercício) e exportar em PDF, WhatsApp ou E-mail.

1.5. Parâmetros de Conformidade (Menu Configurações -> Ícone Engrenagem)

Na parte superior da tela Configurações e Backup, o cartão Parâmetros de Conformidade permite ajustar as regras operacionais da empresa:

Alerta Amarelo (dias): Define com quantos dias de antecedência um documento entra em estado de atenção.

Alerta Crítico (dias): Define a janela de urgência máxima antes do vencimento.

Tolerância após vencimento CNH (dias): Define quantos dias após o vencimento da CNH o motorista ainda pode operar (0 = vence no dia; 30 = prazo legal de renovação).

Categorias que exigem Exame Toxicológico: Selecione os chips (A, B, C, D, E) para determinar quais categorias tornam o exame obrigatório no cadastro e na auditoria.

Bloquear vínculo com documento vencido: Quando ativado, impede vincular motoristas irregulares a veículos.

Toque em Salvar Parâmetros para gravar no SQLite e atualizar a memória do aplicativo.

1.6. Importação CSV e Backup JSON

Importação Inteligente: Selecione qualquer arquivo .csv estruturado (Veículos, Motoristas, Vínculos, Tributos ou Parcelas).

Para atualizar dados complementares de veículos já cadastrados (como Capacidade, Valor Venal, Estado e Categoria a partir de uma planilha por placa), selecione Atualizar existentes antes de tocar em Importar CSV / JSON Inteligente. O sistema atualiza os campos da planilha preservando o modelo, a vistoria e o tacógrafo já cadastrados.

Backup e Restauração: Gere um arquivo .json com todas as tabelas (esquema v3) para guardar em nuvem ou restaure os dados em um novo aparelho.

2. Manutenção e Build no GitHub Actions

2.1. Configuração Automática Android (scripts/config_android.py)

Sempre que uma nova permissão nativa, dependência Maven ou regra ProGuard for necessária:

Edite scripts/config_android.py (nunca crie a pasta android/ manualmente no repositório).

Recursos configurados automaticamente pelo script:

Permissões no AndroidManifest.xml: CAMERA, POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM, USE_EXACT_ALARM, RECEIVE_BOOT_COMPLETED e VIBRATE.

Dependência empacotada do OCR latino do MLKit (com.google.mlkit:text-recognition:16.0.1) para leitura 100% offline.

Arquivo android/app/proguard-rules.pro e desabilitação de checkReleaseBuilds no Lint para garantir estabilidade do build --release no GitHub Actions.
