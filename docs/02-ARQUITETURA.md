Arquitetura de Software e Banco de Dados — Gestão de Frotas

Última atualização: 2026-12-04

1. Stack Tecnológica (Custo Zero & Offline-First)

Framework e Linguagem: Flutter (Channel Stable) + Dart 3+ com Material 3.

Alvo de Compilação: Android Nativo (.apk) compilado via GitHub Actions (.github/workflows/build-apk.yml), responsivo para Celular (< 600dp) e Tablet (>= 600dp).

Banco de Dados Local: SQLite via sqflite + path (PRAGMA foreign_keys = ON).

Notificações Locais: flutter_local_notifications + timezone (alertas programados nos marcos de 30, 15 e 7 dias).

Manipulação de Arquivos, Backup e Relatórios: file_picker, csv, path_provider e share_plus (suporte a exportação CSV e PDF e compartilhamento de resumo/anexos para canais como WhatsApp e E-mail).

Formatação Regional: intl (datas DD/MM/AAAA na UI, YYYY-MM-DD / ISO-8601 na persistência e moeda R$ 0,00).

2. Modelagem do Banco de Dados (SQLite)

Todas as tabelas incluem colunas de controle e sincronização (created_at, updated_at, sync_status) para suportar evolução futura sem quebra do esquema local.

Tabelas e Relacionamentos

veiculos

id (TEXT PK — UUID v4)

placa (TEXT UNIQUE NOT NULL — formato antigo ou Mercosul em maiúsculo)

modelo (TEXT NOT NULL)

ano (INTEGER NOT NULL)

tipo (TEXT NOT NULL — Caminhão, Utilitário, Passeio, Moto, Outro)

status (TEXT NOT NULL — Ativo, Em Manutenção, Inativo)

validade_tacografo (TEXT NULL — ISO-8601 YYYY-MM-DD)

data_vistoria (TEXT NOT NULL — ISO-8601 YYYY-MM-DD)

created_at, updated_at (TEXT NOT NULL), sync_status (INTEGER DEFAULT 0)

motoristas

id (TEXT PK — UUID v4)

nome (TEXT NOT NULL)

cpf (TEXT UNIQUE NOT NULL — 11 dígitos numéricos)

telefone (TEXT)

categoria_cnh (TEXT NOT NULL — A, B, AB, C, D, E)

validade_cnh (TEXT — ISO-8601 YYYY-MM-DD)

validade_toxicologico (TEXT NULL — ISO-8601 YYYY-MM-DD, obrigatório para categorias C, D e E)

status (TEXT NOT NULL — Ativo, Inativo)

perfil_acesso (TEXT DEFAULT 'motorista')

created_at, updated_at (TEXT NOT NULL), sync_status (INTEGER DEFAULT 0)

vinculos

id (TEXT PK — UUID v4)

veiculo_id (TEXT FK -> veiculos.id ON DELETE CASCADE)

motorista_id (TEXT FK -> motoristas.id ON DELETE RESTRICT)

data_inicio (TEXT NOT NULL — ISO-8601 YYYY-MM-DD)

data_fim (TEXT NULL — ISO-8601 YYYY-MM-DD)

ativo (INTEGER NOT NULL DEFAULT 1 — 1 = ativo, 0 = encerrado)

created_at, updated_at (TEXT NOT NULL), sync_status (INTEGER DEFAULT 0)

tributos

id (TEXT PK — UUID v4)

veiculo_id (TEXT FK -> veiculos.id ON DELETE CASCADE)

tipo_tributo (TEXT NOT NULL — IPVA ou Licenciamento)

ano_exercicio (INTEGER NOT NULL)

total_parcelas (INTEGER NOT NULL — 1 cota única, 2..N parcelado)

valor_total (REAL NOT NULL)

status_geral (TEXT NOT NULL — Em Aberto, Quitado)

created_at, updated_at (TEXT NOT NULL), sync_status (INTEGER DEFAULT 0)

tributo_parcelas

id (TEXT PK — UUID v4)

tributo_id (TEXT FK -> tributos.id ON DELETE CASCADE)

numero_parcela (INTEGER NOT NULL)

valor_parcela (REAL NOT NULL)

data_vencimento (TEXT NOT NULL — ISO-8601 YYYY-MM-DD)

data_pagamento (TEXT NULL — ISO-8601 YYYY-MM-DD)

status (TEXT NOT NULL — Pendente, Pago, Atrasado)

created_at, updated_at (TEXT NOT NULL), sync_status (INTEGER DEFAULT 0)

3. Mapa de Telas, Navegação e Camadas Principais

App Principal (lib/main.dart): define o título 'Gestão de Frotas' no AdaptiveScaffold, alterna as abas principais (Dashboard, Veículos, Motoristas, Financeiro), abre ImportExportScreen pelas configurações e dispara recargas coordenadas via _versaoRecarga.

Dashboard (lib/presentation/screens/dashboard/dashboard_screen.dart): exibe resumo do semáforo, indicadores financeiros, totais de frota e próximos vencimentos.

Veículos e Vínculos (lib/presentation/screens/veiculos/veiculos_screen.dart, lib/presentation/screens/veiculo_detail_screen.dart, lib/presentation/screens/veiculo_form_screen.dart, lib/data/repositories/vinculo_repository.dart): gerencia cadastro, filtro Vinculados, ação para vincular motorista em veículos ativos (mesmo sem vínculo ativo prévio), sinalização de restrições no seletor e confirmação prévia ao encerrar vínculo.

Motoristas (lib/presentation/screens/motoristas/motoristas_screen.dart, lib/presentation/screens/motorista_form_screen.dart): gerencia cadastro com máscara/validação de CPF e abertura de detalhes/histórico ao tocar no motorista.

Financeiro e Relatórios (lib/presentation/screens/financeiro/financeiro_screen.dart, lib/presentation/screens/financeiro/tributo_form_screen.dart, lib/data/repositories/tributo_repository.dart, lib/core/services/relatorio_service.dart): gerencia parcelas, confirmação ao marcar como pago ou desfazer pagamento, atualização imediata da tela via _carregar(), geração de relatórios financeiros e de IPVA (separados por motorista), exportação em PDF/CSV e envio por WhatsApp e E-mail.

Importação e Backup (lib/presentation/screens/config/import_export_screen.dart, lib/core/services/csv_backup_service.dart): gerencia importação CSV/JSON com detecção automática, política de duplicados (ImportDuplicatePolicy) e backup/restauração JSON.

4. Árvore de Arquivos do Projeto

gestao_de_frotas/
├── pubspec.yaml
├── android/
└── lib/
    ├── main.dart
    ├── core/
    │   ├── theme/
    │   │   └── app_theme.dart
    │   ├── utils/
    │   │   ├── date_helper.dart
    │   │   ├── currency_helper.dart
    │   │   └── validators.dart
    │   └── services/
    │       ├── notification_service.dart
    │       ├── csv_backup_service.dart
    │       └── relatorio_service.dart
    ├── data/
    │   ├── database/
    │   │   └── database_helper.dart
    │   ├── models/
    │   │   ├── veiculo_model.dart
    │   │   ├── motorista_model.dart
    │   │   ├── vinculo_model.dart
    │   │   ├── tributo_model.dart
    │   │   └── alerta_item_model.dart
    │   └── repositories/
    │       ├── veiculo_repository.dart
    │       ├── motorista_repository.dart
    │       ├── vinculo_repository.dart
    │       ├── tributo_repository.dart
    │       └── dashboard_repository.dart
    └── presentation/
        ├── widgets/
        │   ├── adaptive_scaffold.dart
        │   └── semaforo_badge.dart
        └── screens/
            ├── dashboard/
            │   └── dashboard_screen.dart
            ├── veiculos/
            │   ├── veiculos_screen.dart
            │   ├── veiculo_detail_screen.dart
            │   └── veiculo_form_screen.dart
            ├── motoristas/
            │   ├── motoristas_screen.dart
            │   └── motorista_form_screen.dart
            ├── financeiro/
            │   ├── financeiro_screen.dart
            │   └── tributo_form_screen.dart
            └── config/
                └── import_export_screen.dart


---

## Histórico Consolidado de Atualizações Arquiteturais

* **`lib/presentation/screens/veiculos/veiculo_detail_screen.dart`:** Organiza o cabeçalho de vínculos com `Wrap`, mantém o fluxo de vínculo disponível para veículos `Ativo` e condiciona o encerramento de vínculos à confirmação do usuário antes de chamar `VinculoRepository.encerrarVinculo`.
* **`lib/presentation/screens/financeiro/financeiro_screen.dart` e `lib/core/services/relatorio_service.dart`:** Expõem o gatilho de relatórios na barra de filtros (ao lado de `Licenciamento`), consultam `tributos`, `tributo_parcelas`, `veiculos`, `vinculos` e `motoristas` via SQLite, consolidam IPVA por motorista e exportam em PDF/CSV com compartilhamento via `share_plus` (WhatsApp e E-mail).
* **`lib/presentation/screens/dashboard/dashboard_screen.dart`:** Associa cada `AlertaItemModel` (`cnh`, `toxicologico`, `vistoria`, `tacografo`, `tributo`) a ações de atualização de status/validade, disparando recarregamento do resumo (`DashboardRepository.carregarResumo`) e callback `onAtualizarTudo`.
* **`lib/presentation/screens/motoristas/motoristas_screen.dart` e `lib/data/repositories/motorista_repository.dart`:** Encapsulam a mudança de status de `MotoristaModel` em `MotoristaRepository.atualizar` (com atualização de `updated_at` e `sync_status`), verificam vínculos ativos ao inativar e integram visualização de detalhes e histórico de veículos.

* # ARQUITETURA DO SISTEMA — GESTÃO DE FROTAS

## 1. Estilo Arquitetural
O aplicativo adota uma arquitetura em camadas inspirada em **Clean Architecture Pragmática** combinada com o padrão **Repository**, otimizada para execução 100% offline em dispositivos Android:

```text
+-------------------------------------------------------------------+
|                     PRESENTATION LAYER (UI)                       |
|  Screens (Dashboard, Veículos, Motoristas, Financeiro, Config)    |
|  Widgets (AdaptiveScaffold, ParametrosConformidadeCard)           |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                    CORE / SERVICES & UTILS                        |
|  CnhQrParserService | CsvBackupService | NotificationService      |
|  DateHelper | Validators                                          |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                         DATA LAYER                                |
|  Repositories (Veiculo, Motorista, Vinculo, Tributo, Config)      |
|  Models (VeiculoModel, MotoristaModel, ParametrosConformidade...) |
|  DatabaseHelper (SQLite Singleton - gestao_frotas.db v2)          |
+-------------------------------------------------------------------+
2. Modelo de Dados Relacional (SQLite v2 — 6 Tabelas)
2.1. veiculos
id (TEXT PK), placa (TEXT UNIQUE NOT NULL), modelo (TEXT NOT NULL), ano (INTEGER NOT NULL), tipo (TEXT NOT NULL), status (TEXT NOT NULL), validade_tacografo (TEXT NULL), data_vistoria (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.2. motoristas
id (TEXT PK), nome (TEXT NOT NULL), cpf (TEXT UNIQUE NOT NULL), telefone (TEXT NOT NULL), categoria_cnh (TEXT NOT NULL), validade_cnh (TEXT NOT NULL), validade_toxicologico (TEXT NULL), status (TEXT NOT NULL), perfil_acesso (TEXT DEFAULT 'motorista'), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.3. vinculos
id (TEXT PK), veiculo_id (TEXT FK -> veiculos.id CASCADE), motorista_id (TEXT FK -> motoristas.id RESTRICT), data_inicio (TEXT NOT NULL), data_fim (TEXT NULL), ativo (INTEGER DEFAULT 1), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.4. tributos
id (TEXT PK), veiculo_id (TEXT FK -> veiculos.id CASCADE), tipo_tributo (TEXT NOT NULL), ano_exercicio (INTEGER NOT NULL), total_parcelas (INTEGER NOT NULL), valor_total (REAL NOT NULL), status_geral (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.5. tributo_parcelas
id (TEXT PK), tributo_id (TEXT FK -> tributos.id CASCADE), numero_parcela (INTEGER NOT NULL), valor_parcela (REAL NOT NULL), data_vencimento (TEXT NOT NULL), data_pagamento (TEXT NULL), status (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.6. configuracoes_conformidade (Singleton id = 1)
id (INTEGER PRIMARY KEY CHECK id = 1)

dias_alerta_amarelo (INTEGER NOT NULL DEFAULT 30)

dias_alerta_vermelho (INTEGER NOT NULL DEFAULT 15)

dias_tolerancia_cnh (INTEGER NOT NULL DEFAULT 0)

categorias_toxicologico (TEXT NOT NULL DEFAULT 'C,D,E')

bloquear_vinculo_vencido (INTEGER NOT NULL DEFAULT 1)

updated_at (TEXT NOT NULL)

3. Fluxo de Automação via QR Code da CNH
Usuário aciona Escanear QR Code da CNH em MotoristaFormScreen.

CnhScannerScreen inicializa MobileScannerController (pacote mobile_scanner) com suporte a lanterna e trava contra dupla leitura (_processado).

Ao detectar código, CnhQrParserService.extrair(raw) processa o texto e retorna DadosCnhLida.

MotoristaFormScreen aplica máscara (Validators.formatarCpf), preenche nome/categoria/validade e habilita dinamicamente o campo de Exame Toxicológico conforme ConfiguracaoRepository.atual.listaCategoriasToxicologico.

4. Pipeline de Build Android (CI/CD)

# ARQUITETURA DO SISTEMA — GESTÃO DE FROTAS

## 1. Estilo Arquitetural
O aplicativo adota uma arquitetura em camadas inspirada em **Clean Architecture Pragmática** combinada com o padrão **Repository**, otimizada para execução 100% offline em dispositivos Android:

```text
+-------------------------------------------------------------------+
|                     PRESENTATION LAYER (UI)                       |
|  Screens (Dashboard, Veículos, Motoristas, Financeiro, Config)    |
|  Widgets (AdaptiveScaffold, ParametrosConformidadeCard)           |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                    CORE / SERVICES & UTILS                        |
|  CnhQrParserService (Zlib/VIO) | CsvBackupService                 |
|  NotificationService | DateHelper | Validators                    |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                         DATA LAYER                                |
|  Repositories (Veiculo, Motorista, Vinculo, Tributo, Config)      |
|  Models (VeiculoModel, MotoristaModel, ParametrosConformidade...) |
|  DatabaseHelper (SQLite Singleton - gestao_frotas.db v2)          |
+-------------------------------------------------------------------+
Trigger: Push/Dispatch no GitHub Actions.
# ARQUITETURA DO SISTEMA — GESTÃO DE FROTAS

## 1. Estilo Arquitetural
O aplicativo adota uma arquitetura em camadas inspirada em **Clean Architecture Pragmática** combinada com o padrão **Repository**, otimizada para execução 100% offline e uso contínuo em **tablets Android de 11 polegadas em modo paisagem**:

```text
+-------------------------------------------------------------------+
|                     PRESENTATION LAYER (UI)                       |
|  Screens (Dashboard + Filtros Categoria, Veículos, Motoristas,    |
|           Financeiro, Config) | Modais Responsivos (useSafeArea)  |
|  Widgets (AdaptiveScaffold, ParametrosConformidadeCard)           |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                    CORE / SERVICES & UTILS                        |
|  CnhOcrService (MLKit Text Recognition) | CsvBackupService        |
|  RelatorioService | NotificationService | DateHelper | Validators |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                         DATA LAYER                                |
|  Repositories (Dashboard, Veiculo, Motorista, Vinculo, Tributo,   |
|                ConfiguracaoRepository)                            |
|  Models (VeiculoModel, MotoristaModel, AlertaItemModel...)        |
|  DatabaseHelper (SQLite Singleton - gestao_frotas.db v2)          |
+-------------------------------------------------------------------+
2. Modelo de Dados Relacional (SQLite v2 — 6 Tabelas)
2.1. veiculos
id (TEXT PK), placa (TEXT UNIQUE NOT NULL), modelo (TEXT NOT NULL), ano (INTEGER NOT NULL), tipo (TEXT NOT NULL), status (TEXT NOT NULL), validade_tacografo (TEXT NULL), data_vistoria (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.2. motoristas
id (TEXT PK), nome (TEXT NOT NULL), cpf (TEXT UNIQUE NOT NULL), telefone (TEXT NOT NULL), categoria_cnh (TEXT NOT NULL), validade_cnh (TEXT NOT NULL), validade_toxicologico (TEXT NULL), status (TEXT NOT NULL), perfil_acesso (TEXT DEFAULT 'motorista'), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.3. vinculos
id (TEXT PK), veiculo_id (TEXT FK -> veiculos.id CASCADE), motorista_id (TEXT FK -> motoristas.id RESTRICT), data_inicio (TEXT NOT NULL), data_fim (TEXT NULL), ativo (INTEGER DEFAULT 1), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.4. tributos
id (TEXT PK), veiculo_id (TEXT FK -> veiculos.id CASCADE), tipo_tributo (TEXT NOT NULL), ano_exercicio (INTEGER NOT NULL), total_parcelas (INTEGER NOT NULL), valor_total (REAL NOT NULL), status_geral (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.5. tributo_parcelas
id (TEXT PK), tributo_id (TEXT FK -> tributos.id CASCADE), numero_parcela (INTEGER NOT NULL), valor_parcela (REAL NOT NULL), data_vencimento (TEXT NOT NULL), data_pagamento (TEXT NULL), status (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.6. configuracoes_conformidade (Singleton id = 1)
id (INTEGER PRIMARY KEY CHECK id = 1)

dias_alerta_amarelo (INTEGER NOT NULL DEFAULT 30)

dias_alerta_vermelho (INTEGER NOT NULL DEFAULT 15)

dias_tolerancia_cnh (INTEGER NOT NULL DEFAULT 0)

categorias_toxicologico (TEXT NOT NULL DEFAULT 'C,D,E')

bloquear_vinculo_vencido (INTEGER NOT NULL DEFAULT 1)

updated_at (TEXT NOT NULL)

3. Fluxo de Automação via OCR da Frente da CNH
Na tela MotoristaFormScreen, o operador toca em Fotografar CNH (câmera nativa via image_picker) ou Galeria / Print CDT.

CnhOcrService.lerImagemCnh() processa a imagem localmente com TextRecognizer(script: TextRecognitionScript.latin) (modelo text-recognition:16.0.1 empacotado no APK).

analisarTextoCnh() extrai:

CPF: 11 dígitos validados matematicamente (Validators.validarCpf);

Nome: busca pelo rótulo NOME ou linha limpa em caixa alta filtrando termos institucionais;

Categoria: leitura do campo CAT. HAB. ou linhas de categoria com data (CNH 2022+), ignorando o cabeçalho fixo ACC A B C D E;

Validade da CNH: maior data DD/MM/AAAA presente no documento.

MotoristaFormScreen aplica máscara no CPF, preenche os campos e ativa o Exame Toxicológico conforme ConfiguracaoRepository.atual.listaCategoriasToxicologico.

4. Pipeline de Build Android (CI/CD)
Trigger: Push/Dispatch no GitHub Actions.

Etapas: flutter create . --platforms=android (quando ausente) -> python3 scripts/config_android.py (Manifest, Gradle SDK 36, MLKit OCR empacotado, proguard-rules.pro e desabilitação de lintVitalAnalyzeRelease) -> flutter pub get -> flutter analyze --no-fatal-infos -> flutter build apk --release.

Etapas: flutter create . --platforms=android (quando ausente) -> execução de python3 scripts/config_android.py -> flutter pub get -> flutter analyze --no-fatal-infos -> flutter build apk --release.
ARQUITETURA DO SISTEMA — GESTÃO DE FROTAS

1. Estilo Arquitetural

O aplicativo adota uma arquitetura em camadas inspirada em Clean Architecture Pragmática combinada com o padrão Repository, otimizada para execução 100% offline e uso contínuo em tablets Android de 11 polegadas em modo paisagem:

+-------------------------------------------------------------------+
|                     PRESENTATION LAYER (UI)                       |
|  Screens (Dashboard + Filtros Categoria, Veículos Mestre-Detalhe, |
|           Motoristas, Financeiro, Config) | Modais (useSafeArea)  |
|  Widgets (AdaptiveScaffold, ParametrosConformidadeCard)           |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                    CORE / SERVICES & UTILS                        |
|  CnhOcrService (MLKit Text Recognition) | CsvBackupService        |
|  RelatorioService | NotificationService | DateHelper | Validators |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                         DATA LAYER                                |
|  Repositories (Dashboard, Veiculo, Motorista, Vinculo, Tributo,   |
|                ConfiguracaoRepository)                            |
|  Models (VeiculoModel, MotoristaModel, AlertaItemModel...)        |
|  DatabaseHelper (SQLite Singleton - gestao_frotas.db v3)          |
+-------------------------------------------------------------------+


2. Modelo de Dados Relacional (SQLite v3 — 6 Tabelas)

2.1. veiculos

id (TEXT PK)

placa (TEXT UNIQUE NOT NULL)

modelo (TEXT NOT NULL)

ano (INTEGER NOT NULL)

tipo (TEXT NOT NULL — ex.: PASSAGEIRO ONIBUS, MISTO CAMIONETA, PASSAGEIRO MICROONIBUS, PAS/MICROONIB, PAS/ONIBUS, RESERVA)

capacidade (INTEGER NULL — lotação de passageiros/lugares)

valor_venal (REAL NULL — valor venal de referência em R$)

uf_emplacamento (TEXT NULL — estado/situação de emplacamento, ex.: GO, DF, EM 2025 - DF)

status (TEXT NOT NULL)

validade_tacografo (TEXT NULL)

data_vistoria (TEXT NOT NULL)

created_at (TEXT NOT NULL)

updated_at (TEXT NOT NULL)

sync_status (INTEGER NOT NULL DEFAULT 0)

2.2. motoristas

id (TEXT PK), nome (TEXT NOT NULL), cpf (TEXT UNIQUE NOT NULL), telefone (TEXT NOT NULL), categoria_cnh (TEXT NOT NULL), validade_cnh (TEXT NOT NULL), validade_toxicologico (TEXT NULL), status (TEXT NOT NULL), perfil_acesso (TEXT DEFAULT 'motorista'), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.3. vinculos

id (TEXT PK), veiculo_id (TEXT FK -> veiculos.id CASCADE), motorista_id (TEXT FK -> motoristas.id RESTRICT), data_inicio (TEXT NOT NULL), data_fim (TEXT NULL), ativo (INTEGER DEFAULT 1), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.4. tributos

id (TEXT PK), veiculo_id (TEXT FK -> veiculos.id CASCADE), tipo_tributo (TEXT NOT NULL), ano_exercicio (INTEGER NOT NULL), total_parcelas (INTEGER NOT NULL), valor_total (REAL NOT NULL), status_geral (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.5. tributo_parcelas

id (TEXT PK), tributo_id (TEXT FK -> tributos.id CASCADE), numero_parcela (INTEGER NOT NULL), valor_parcela (REAL NOT NULL), data_vencimento (TEXT NOT NULL), data_pagamento (TEXT NULL), status (TEXT NOT NULL), created_at (TEXT), updated_at (TEXT), sync_status (INTEGER DEFAULT 0).

2.6. configuracoes_conformidade (Singleton id = 1)

id (INTEGER PRIMARY KEY CHECK id = 1)

dias_alerta_amarelo (INTEGER NOT NULL DEFAULT 30)

dias_alerta_vermelho (INTEGER NOT NULL DEFAULT 15)

dias_tolerancia_cnh (INTEGER NOT NULL DEFAULT 0)

categorias_toxicologico (TEXT NOT NULL DEFAULT 'C,D,E')

bloquear_vinculo_vencido (INTEGER NOT NULL DEFAULT 1)

updated_at (TEXT NOT NULL)

3. Fluxo de Automação via OCR da Frente da CNH

Na tela MotoristaFormScreen, o operador toca em Fotografar CNH (câmera nativa via image_picker) ou Galeria / Print CDT.

CnhOcrService.lerImagemCnh() processa a imagem localmente com TextRecognizer(script: TextRecognitionScript.latin) (modelo text-recognition:16.0.1 empacotado no APK).

analisarTextoCnh() extrai:

CPF: 11 dígitos validados matematicamente (Validators.validarCpf);

Nome: busca pelo rótulo NOME ou linha limpa em caixa alta filtrando termos institucionais;

Categoria: leitura do campo CAT. HAB. ou linhas de categoria com data (CNH 2022+), ignorando o cabeçalho fixo ACC A B C D E;

Validade da CNH: maior data DD/MM/AAAA presente no documento.

MotoristaFormScreen aplica máscara no CPF, preenche os campos e ativa o Exame Toxicológico conforme ConfiguracaoRepository.atual.listaCategoriasToxicologico.

4. Pipeline de Importação Inteligente (CsvBackupService)

Detecção de Metadados: Ignora automaticamente linhas iniciais de exportação de planilhas (Colunas1,Colunas2...) antes do cabeçalho real.

Mapeamento Flexível de Colunas: Reconhece colunas tanto no formato técnico (tipo, ano, capacidade, valor_venal, uf_emplacamento) quanto no formato de planilha gerencial (VEICULOS, Ano de Fabricação, Placa, CAP, VALOR VENAL, ESTADO).

Mesclagem Segura (updateExisting): Ao atualizar um veículo existente pela placa, preserva modelo, status, data_vistoria e validade_tacografo já registrados no banco caso o CSV importado não informe essas colunas.

5. Pipeline de Build Android (CI/CD)

Trigger: Push/Dispatch no GitHub Actions.

Etapas: flutter create . --platforms=android (quando ausente) -> python3 scripts/config_android.py (Manifest, Gradle SDK 36, MLKit OCR empacotado, proguard-rules.pro e desabilitação de lintVitalAnalyzeRelease) -> flutter pub get -> flutter analyze --no-fatal-infos -> flutter build apk --release.
