Arquitetura de Software e Banco de Dados — Gestão de Frotas

Última atualização: 2026-12-04

1. Stack Tecnológica (Custo Zero & Offline-First)

Framework e Linguagem: Flutter (Channel Stable) + Dart 3+ com Material 3.

Alvo de Compilação: Android Nativo (.apk) compilado via GitHub Actions (build-apk.yml), responsivo para Celular (< 600dp) e Tablet (>= 600dp).

Banco de Dados Local: SQLite via sqflite + path.

Notificações Locais: flutter_local_notifications + timezone (alertas programados nos marcos de 30, 15 e 7 dias).

Manipulação de Arquivos, Backup e Relatórios: file_picker (FileType.any + verificação de extensão e leitura via path ou bytes), csv (parser/exportador UTF-8 com suporte a , e ;, remoção de BOM e normalização de null/NaN), path_provider e share_plus.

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

Exibe ícone de engrenagem (Icons.settings) para acessar a tela de Configurações / Importação e Backup / Relatórios.

< 600dp (Celular): NavigationBar inferior.

>= 600dp (Tablet): NavigationRail lateral permanente e visualização dividida.

Telas Principais:

Dashboard (dashboard_screen.dart) — layout reorganizado para evitar corte de cabeçalho e quebra estreita nos cards de vencimentos.

Veículos (veiculos_screen.dart, veiculo_detail_screen.dart, veiculo_form_screen.dart) — com filtro Vinculados, ação visível de vincular motorista e sinalização de restrições no seletor.

Motoristas (motoristas_screen.dart, motorista_form_screen.dart) — com máscara de CPF de 11 dígitos preservando o cursor e abertura de detalhes ao tocar no motorista.

Financeiro / Tributos (financeiro_screen.dart, tributo_form_screen.dart)

Importação, Backup e Relatórios (import_export_screen.dart) — com seleção da política de duplicados (ImportDuplicatePolicy), importação inteligente CSV/JSON, backup/restauração JSON e seção Relatórios (Financeiro e IPVA por motorista com exportação CSV via RelatorioService).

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

                ### Camada de Apresentação e Serviços — Vínculos, Financeiro e Relatórios
* **`lib/presentation/screens/veiculos/veiculo_detail_screen.dart`:** Gerencia a exibição do veículo, vínculos ativos, histórico e ações de vincular/encerrar vínculo com confirmação prévia via `AlertDialog` e recarregamento de estado local após alterações.
* **`lib/presentation/screens/financeiro/financeiro_screen.dart`:** Coordena os cards de resumo financeiro, filtros de busca/status/tipo, confirmação para alteração de pagamento de parcelas, recarga imediata do estado a partir do `TributoRepository` e a seção de **Relatórios** embutida.
* **`lib/core/services/relatorio_service.dart`:** Consulta `tributos`, `tributo_parcelas`, `veiculos`, `vinculos` e `motoristas` no SQLite via `DatabaseHelper`, agrupa o IPVA por motorista (priorizando vínculo ativo e recorrendo ao último vínculo) e exporta em **CSV** ou **PDF** para compartilhamento (incluindo fluxos de **WhatsApp** e **E-mail** via `share_plus`).
