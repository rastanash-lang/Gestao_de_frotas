Arquitetura de Software e Banco de Dados — Gestão de Frotas

Última atualização: 2026-12-03

1. Stack Tecnológica (Custo Zero & Offline-First)

Framework e Linguagem: Flutter (Channel Stable) + Dart 3+ com Material 3.

Alvo de Compilação: Android Nativo (.apk) compilado via GitHub Actions (build-apk.yml), responsivo para Celular (< 600dp) e Tablet (>= 600dp).

Banco de Dados Local: SQLite via sqflite + path.

Notificações Locais: flutter_local_notifications + timezone (alertas programados nos marcos de 30, 15 e 7 dias).

Manipulação de Arquivos (CSV/JSON/Backup): file_picker (FileType.any + verificação de extensão e leitura via path ou bytes), csv (parser UTF-8 com suporte a , e ;, remoção de BOM e normalização de null/NaN), path_provider e share_plus.

Formatação Regional: intl (datas DD/MM/AAAA na UI, YYYY-MM-DD / ISO-8601 na persistência e moeda R$ 0,00).

2. Modelagem do Banco de Dados (SQLite)

Todas as tabelas incluem colunas de auditoria e sincronização (created_at, updated_at, sync_status) para permitir futura integração com nuvem (Supabase/REST) e perfil de motorista sem refatorar o esquema local.

Tabelas e Relacionamentos

veiculos

id (TEXT PK — UUID v4; preservado quando fornecido na importação para manter integridade com vínculos/tributos)

placa (TEXT UNIQUE NOT NULL — formato AAA0000 ou AAA0A00 em maiúsculo)

modelo (TEXT NOT NULL)

ano (INTEGER NOT NULL)

tipo (TEXT NOT NULL — Caminhão, Utilitário, Passeio, Moto, Outro)

status (TEXT NOT NULL — Ativo, Em Manutenção, Inativo)

validade_tacografo (TEXT NULL — ISO-8601 YYYY-MM-DD)

data_vistoria (TEXT NOT NULL — ISO-8601 YYYY-MM-DD)

created_at, updated_at (TEXT NOT NULL), sync_status (INTEGER DEFAULT 0)

motoristas

id (TEXT PK — UUID v4; preservado quando fornecido na importação)

nome (TEXT NOT NULL)

cpf (TEXT UNIQUE NOT NULL — 11 dígitos numéricos)

telefone (TEXT — pode ser vazio/nulo na importação higienizada; verificar regra NOT NULL no banco)

categoria_cnh (TEXT NOT NULL — A, B, AB, C, D, E)

validade_cnh (TEXT — ISO-8601 YYYY-MM-DD; pode ser nulo em registros importados incompletos)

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

3. Mapa de Telas, Navegação e Arquitetura Responsiva

App Principal (lib/main.dart): define o título fixo 'Gestão de Frotas' no AdaptiveScaffold, alterna os destinos (Dashboard, Veículos, Motoristas, Financeiro) e abre ImportExportScreen ao acionar o ícone de configurações.

Scaffold Mestre (AdaptiveScaffold):

Exibe ícone de engrenagem (Icons.settings) para acessar a tela de Configurações.

< 600dp (Celular): NavigationBar inferior.

>= 600dp (Tablet): NavigationRail lateral permanente e visualização dividida.

Telas Principais:

Dashboard (dashboard_screen.dart)

Veículos (veiculos_screen.dart, veiculo_detail_screen.dart, veiculo_form_screen.dart)

Motoristas (motoristas_screen.dart, motorista_form_screen.dart)

Financeiro / Tributos (financeiro_screen.dart, tributo_form_screen.dart)

Configurações — Backup, Restauração e Importação Inteligente (import_export_screen.dart), organizada por seções (Backup e Importação de Dados, Alertas e Notificações, Sistema e Sincronização).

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
    │       └── csv_backup_service.dart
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

                5. Atualizações Registradas Nesta Etapa

CsvBackupService: adicionada detecção automática de tabela para vinculos, tributos, tributo_parcelas, veiculos, motoristas e JSON unificado/backup (importarArquivoInteligente() e restaurarBackupJson()), com execução transacional, checagem de chaves estrangeiras e remoção de import não utilizado.

ImportExportScreen: convertida em tela de Configurações por seções (Backup e Importação de Dados funcional + seções reservadas para Alertas/Notificações e Sistema/Sincronização).

AdaptiveScaffold e main.dart: ícone de engrenagem (Icons.settings) na AppBar e título fixo 'Gestão de Frotas'.
