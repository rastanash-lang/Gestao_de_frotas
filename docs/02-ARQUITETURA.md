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
