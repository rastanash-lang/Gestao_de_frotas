---
name: 03-arquitetura-dados
description: Define a stack tecnológica de custo zero, a modelagem completa do banco de dados (ERD), o fluxo de telas e o plano de implementação em etapas (docs/02-ARQUITETURA.md).
---

# Objetivo
Transformar o `docs/01-DRS.md` em um plano técnico sólido, simples e dividido em etapas pequenas de execução.

# Processo
1. Leia `docs/01-DRS.md` e a skill `04-identidade-memoria`.
2. Gere o documento completo para `docs/02-ARQUITETURA.md` contendo:
   - **1. Stack Tecnológica:** Frontend, banco de dados e hospedagem (custo zero, Mobile-First / PWA).
   - **2. Modelagem do Banco de Dados (ERD):** Todas as tabelas/entidades com campos, tipos de dados, chaves primárias (PK), chaves estrangeiras (FK), relacionamentos (1:1, 1:N, N:M) e diagrama Mermaid.
   - **3. Mapa de Telas e Fluxo de Dados:** Lista das telas do app e como os dados trafegam entre elas.
   - **4. Árvore de Pastas e Arquivos:** Estrutura exata que será criada em `lib/` (ex: `lib/models/`, `lib/database/`, `lib/screens/`, `lib/widgets/`) e dependências do `pubspec.yaml`.
   - **5. Plano de Implementação por Etapas:** Divida o desenvolvimento em **4 ou 5 etapas pequenas** (ex.: Etapa 1: Setup + Banco; Etapa 2: Cadastros base; Etapa 3: Regras/Alertas; Etapa 4: Relatórios e acabamento PWA).

# Restrição
Não escreva o código final das telas nesta etapa.
