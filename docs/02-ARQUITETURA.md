# Arquitetura de Software e Banco de Dados — Gestão de Frotas

## 1. Stack Tecnológica (Custo Zero & Offline-First)
- **Framework e Linguagem:** Flutter (Channel Stable) + Dart 3+ com Material 3.
- **Alvo de Compilação:** Android Nativo (`.apk`) compilado via GitHub Actions (`build-apk.yml`), responsivo para **Celular** (< 600dp) e **Tablet** (>= 600dp).
- **Banco de Dados Local:** SQLite via pacote `sqflite` + `path`.
- **Notificações Locais:** `flutter_local_notifications` + `timezone` (para disparos programados nos marcos de 30, 15 e 7 dias).
- **Manipulação de Arquivos (CSV/Backup):** `file_picker` (seleção de CSV), `csv` (parser UTF-8), `path_provider` e `share_plus` (exportação de backup).
- **Formatação Regional:** `intl` (datas `DD/MM/AAAA` e moeda `R$ 0,00`).

---

## 2. Modelagem do Banco de Dados (SQLite)

Todas as tabelas incluem colunas de auditoria e sincronização (`created_at`, `updated_at`, `sync_status`) para permitir futura integração com nuvem (Supabase/REST) e perfil de motorista sem necessidade de refatorar o esquema local.

### Diagrama Entidade-Relacionamento (ERD)

```mermaid
erDiagram
    VEICULOS ||--o{ VINCULOS : possui
    MOTORISTAS ||--o{ VINCULOS : alocado_em
    VEICULOS ||--o{ TRIBUTOS : gera
    TRIBUTOS ||--|{ TRIBUTO_PARCELAS : dividido_em

    VEICULOS {
        string id PK
        string placa UK
        string modelo
        int ano
        string tipo
        string status
        string validade_tacografo
        string data_vistoria
        string created_at
        string updated_at
        int sync_status
    }

    MOTORISTAS {
        string id PK
        string nome
        string cpf UK
        string telefone
        string categoria_cnh
        string validade_cnh
        string validade_toxicologico
        string status
        string perfil_acesso
        string created_at
        string updated_at
        int sync_status
    }

    VINCULOS {
        string id PK
        string veiculo_id FK
        string motorista_id FK
        string data_inicio
        string data_fim
        int ativo
        string created_at
        string updated_at
        int sync_status
    }

    TRIBUTOS {
        string id PK
        string veiculo_id FK
        string tipo_tributo
        int ano_exercicio
        int total_parcelas
        real valor_total
        string status_geral
        string created_at
        string updated_at
        int sync_status
    }

    TRIBUTO_PARCELAS {
        string id PK
        string tributo_id FK
        int numero_parcela
        real valor_parcela
        string data_vencimento
        string data_pagamento
        string status
        string created_at
        string updated_at
        int sync_status
    }
```

### Especificação das Tabelas

1. **`veiculos`**
   - `id` (TEXT PK — UUID v4)
   - `placa` (TEXT UNIQUE NOT NULL — formato `AAA0000` ou `AAA0A00` em maiúsculo)
   - `modelo` (TEXT NOT NULL)
   - `ano` (INTEGER NOT NULL)
   - `tipo` (TEXT NOT NULL — `Caminhão`, `Utilitário`, `Passeio`, `Moto`, `Outro`)
   - `status` (TEXT NOT NULL — `Ativo`, `Em Manutenção`, `Inativo`)
   - `validade_tacografo` (TEXT NULL — ISO-8601 `YYYY-MM-DD`, opcional para veículos leves)
   - `data_vistoria` (TEXT NOT NULL — ISO-8601 `YYYY-MM-DD` da próxima vistoria)
   - `created_at`, `updated_at` (TEXT NOT NULL), `sync_status` (INTEGER DEFAULT 0)

2. **`motoristas`**
   - `id` (TEXT PK — UUID v4)
   - `nome` (TEXT NOT NULL)
   - `cpf` (TEXT UNIQUE NOT NULL — apenas 11 dígitos numéricos)
   - `telefone` (TEXT NOT NULL)
   - `categoria_cnh` (TEXT NOT NULL — `A`, `B`, `AB`, `C`, `D`, `E`)
   - `validade_cnh` (TEXT NOT NULL — ISO-8601 `YYYY-MM-DD`)
   - `validade_toxicologico` (TEXT NULL — ISO-8601 `YYYY-MM-DD`, obrigatório para categorias C, D e E)
   - `status` (TEXT NOT NULL — `Ativo`, `Inativo`)
   - `perfil_acesso` (TEXT DEFAULT `'motorista'` — reservado para expansão futura)
   - `created_at`, `updated_at` (TEXT NOT NULL), `sync_status` (INTEGER DEFAULT 0)

3. **`vinculos`**
   - `id` (TEXT PK — UUID v4)
   - `veiculo_id` (TEXT FK -> `veiculos.id` ON DELETE CASCADE)
   - `motorista_id` (TEXT FK -> `motoristas.id` ON DELETE RESTRICT)
   - `data_inicio` (TEXT NOT NULL — ISO-8601 `YYYY-MM-DD`)
   - `data_fim` (TEXT NULL — ISO-8601 `YYYY-MM-DD`)
   - `ativo` (INTEGER NOT NULL DEFAULT 1 — `1` = ativo, `0` = encerrado)
   - `created_at`, `updated_at` (TEXT NOT NULL), `sync_status` (INTEGER DEFAULT 0)

4. **`tributos`**
   - `id` (TEXT PK — UUID v4)
   - `veiculo_id` (TEXT FK -> `veiculos.id` ON DELETE CASCADE)
   - `tipo_tributo` (TEXT NOT NULL — `IPVA` ou `Licenciamento`)
   - `ano_exercicio` (INTEGER NOT NULL — ex: `2026`)
   - `total_parcelas` (INTEGER NOT NULL — `1` para cota única, `2..N` para parcelado)
   - `valor_total` (REAL NOT NULL)
   - `status_geral` (TEXT NOT NULL — `Em Aberto`, `Quitado`)
   - `created_at`, `updated_at` (TEXT NOT NULL), `sync_status` (INTEGER DEFAULT 0)

5. **`tributo_parcelas`**
   - `id` (TEXT PK — UUID v4)
   - `tributo_id` (TEXT FK -> `tributos.id` ON DELETE CASCADE)
   - `numero_parcela` (INTEGER NOT NULL — `1`, `2`, `3`...)
   - `valor_parcela` (REAL NOT NULL)
   - `data_vencimento` (TEXT NOT NULL — ISO-8601 `YYYY-MM-DD`)
   - `data_pagamento` (TEXT NULL — ISO-8601 `YYYY-MM-DD`)
   - `status` (TEXT NOT NULL — `Pendente`, `Pago`, `Atrasado`)
   - `created_at`, `updated_at` (TEXT NOT NULL), `sync_status` (INTEGER DEFAULT 0)

---

## 3. Mapa de Telas e Arquitetura Responsiva

### Layout Adaptativo (Celular vs. Tablet)
- **Scaffold Mestre (`AdaptiveScaffold`):**
  - Telas `< 600dp` (Celular): `NavigationBar` inferior com 4 destinos principais (`Dashboard`, `Veículos`, `Motoristas`, `Financeiro`) + botão de menu superior para `Importar CSV / Backup`.
  - Telas `>= 600dp` (Tablet): `NavigationRail` lateral permanente e visualização dividida (lista à esquerda + painel de detalhes/ações à direita).

### Fluxo de Telas
1. **Dashboard (`dashboard_screen.dart`):** Cards de resumo do semáforo (Vermelho `<= 7d`, Amarelo `15-30d`, Verde `> 30d`), card financeiro (Pago vs. A Pagar) e lista unificada de alertas ordenados por urgência.
2. **Veículos (`veiculos_screen.dart` & `veiculo_form_screen.dart`):** Lista filtrável por status/placa, cadastro/edição, detalhes de Tacógrafo/Vistoria e gerenciamento de motoristas vinculados (com trava automática RN02).
3. **Motoristas (`motoristas_screen.dart` & `motorista_form_screen.dart`):** Lista com badges de validade da CNH e Exame Toxicológico, cadastro/edição e histórico de veículos conduzidos.
4. **Financeiro / Tributos (`financeiro_screen.dart` & `tributo_form_screen.dart`):** Lançamento de IPVA (cota única ou parcelado) e Licenciamento por veículo, filtro por status/mês e botão de baixa rápida ("Marcar como Pago").
5. **Importação CSV & Backup (`import_export_screen.dart`):** Seleção de arquivo `.csv` para carga inicial de Veículos ou Motoristas, pré-validação de duplicidades (RN04) e exportação de backup completo em `.json`/`.csv`.

---

## 4. Árvore de Arquivos do Projeto

```text
gestao_de_frotas/
├── pubspec.yaml
├── android/                           # Configurações Android (permissões de notificação/armazenamento)
└── lib/
    ├── main.dart                      # Inicialização do SQLite, Intl (pt_BR) e Notificações
    ├── core/
    │   ├── theme/
    │   │   └── app_theme.dart         # Tema Material 3 + cores do Semáforo (Verde/Amarelo/Vermelho)
    │   ├── utils/
    │   │   ├── date_helper.dart       # Cálculo de dias restantes e formatação DD/MM/AAAA
    │   │   ├── currency_helper.dart   # Formatação R$ 0,00
    │   │   └── validators.dart        # Validação de Placa, CPF e regras de bloqueio
    │   └── services/
    │       ├── notification_service.dart # Agendamento de alertas locais (30, 15, 7 dias)
    │       └── csv_backup_service.dart   # Parser CSV de importação e exportação de backup
    ├── data/
    │   ├── database/
    │   │   └── database_helper.dart   # Singleton SQLite, criação de tabelas e índices
    │   ├── models/
    │   │   ├── veiculo_model.dart
    │   │   ├── motorista_model.dart
    │   │   ├── vinculo_model.dart
    │   │   ├── tributo_model.dart
    │   │   └── alerta_item_model.dart # Modelo unificado para o motor de vencimentos
    │   └── repositories/
    │       ├── veiculo_repository.dart
    │       ├── motorista_repository.dart
    │       ├── vinculo_repository.dart
    │       ├── tributo_repository.dart
    │       └── dashboard_repository.dart
    └── presentation/
        ├── widgets/
        │   ├── adaptive_scaffold.dart # Alterna NavigationBar (Celular) e NavigationRail (Tablet)
        │   └── semaforo_badge.dart    # Componente visual padronizado de status/prazo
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
```

---

## 5. Plano de Implementação por Etapas (`05-coding`)

- **Etapa 1 — Estrutura Base, Banco SQLite e Tema Adaptativo:**
  - `pubspec.yaml`, `lib/main.dart`, `lib/core/theme/app_theme.dart`, `lib/core/utils/*`, `lib/data/database/database_helper.dart`, todos os arquivos em `lib/data/models/*` e `lib/presentation/widgets/*`.
- **Etapa 2 — Módulo de Motoristas e Veículos (CRUD + Vínculo com Bloqueio):**
  - `veiculo_repository.dart`, `motorista_repository.dart`, `vinculo_repository.dart` e as telas de listagem, formulário e detalhe de Veículos e Motoristas (aplicando RN01 e RN02).
- **Etapa 3 — Módulo Financeiro (IPVA Cota Única/Parcelado e Licenciamento):**
  - `tributo_repository.dart`, `financeiro_screen.dart` e `tributo_form_screen.dart` com baixa rápida de parcelas e quitação automática (RN03).
- **Etapa 4 — Motor de Alertas (30/15/7 dias), Dashboard Executivo e Notificações:**
  - `dashboard_repository.dart`, `notification_service.dart` e `dashboard_screen.dart` consolidando todos os prazos e totais financeiros.
- **Etapa 5 — Importação Inicial via CSV, Exportação de Backup e Ajustes Android:**
  - `csv_backup_service.dart`, `import_export_screen.dart` (RN04) e permissões do `AndroidManifest.xml` para compilar o `.apk` final no GitHub Actions.
