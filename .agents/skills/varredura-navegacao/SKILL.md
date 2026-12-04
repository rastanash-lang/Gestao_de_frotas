---
name: varredura-navegacao
description: >
  Varre o código e a documentação de um sistema (prioritariamente Flutter/Dart,
  mas adaptável) para detectar buracos de fluxo (informação exibida sem ação
  correspondente, ação sem validação de regra de negócio, regra do DRS sem
  feedback visual) e anti-padrões de navegação/UX. Gera relatório priorizado
  (P0/P1/P2) com evidência arquivo:linha e prompts prontos para implementar
  cada melhoria. Use quando o usuário pedir "varredura", "auditoria de
  navegação", "analisar fluxos", "encontrar falhas de navegação" ou similar.
---

# Skill: Varredura de Navegação e Buracos de Fluxo

## Objetivo

Analisar um sistema (código + documentação) e responder a duas perguntas:

1. **Buracos funcionais** — Onde a tela mostra algo mas não oferece a ação
   prevista, ou oferece uma ação que viola/ignora regra de negócio?
2. **Navegação & UX** — Onde o fluxo é pesado, acoplado, escondido ou
   inconsistente?

Entregar relatório priorizado com evidência e prompts de implementação.

---

## Pré-requisitos (o que a skill espera encontrar)

- Documentação do sistema disponível no repo ou fornecida pelo usuário:
  - DRS (Documento de Requisitos de Software) com RF/RN numerados
  - Arquitetura (stack, modelagem, mapa de telas, árvore de arquivos)
  - Changelog / atualizações recentes
- Código-fonte acessível (por padrão `lib/**` em Flutter; ajustar por stack)
- Skill de memória do projeto (se existir) já carregada — a skill NÃO
  reexplica o sistema, assume que o contexto está disponível.

Se algum doc não estiver acessível, **pedir ao usuário antes de prosseguir**
(não inferir requisitos do código sem gabarito — isso gera falso positivo).

---

## Fluxo de execução

### Fase 0 — Confirmação de escopo (curta, 1 troca)

Perguntar ao usuário, em uma única mensagem:

1. Docs disponíveis: DRS / Arquitetura / Changelog — caminhos?
2. Escopo de código: `lib/**` inteiro ou subpasta?
3. Fora de escopo explícito (ex: não sugerir troca de pacote, não mexer em
   `database_helper.dart`, não propor redesign visual)?
4. Profundidade: `rápida` (só P0) ou `completa` (P0+P1+P2)?

Se o usuário já respondeu isso na ativação, pular a Fase 0.

### Fase 1 — Extração do gabarito (docs)

Ler DRS + Arquitetura e montar internamente:

- **Lista de RF** (ex: RF01 CRUD Veículos, RF03 Vínculo, RF04 Tributos…)
- **Lista de RN** (ex: RN01 placa/CPF únicos, RN02 bloqueio motorista
  vencido, RN03 quitação automática, RN04 importação)
- **Mapa de telas** (do doc de arquitetura) → arquivo real
- **Regras de bloqueio/validação** que devem ter feedback visual

**Regra de ouro:** cada RF e cada RN precisa ser rastreado até uma tela e
uma ação no código. O que não rastrear vira achado (Seção A).

### Fase 2 — Mapeamento do código (sem ler tudo)

1. Listar árvore de `lib/**` (ignorar `android/`, `build/`, `.dart_tool/`,
   testes).
2. Para cada tela em `presentation/screens/**`:
   - Extrair **widgets exibidos** (o que a tela mostra)
   - Extrair **ações disponíveis** (`onPressed`, `onTap`, FAB, menus,
     `Navigator.push`, chamadas a repositório)
   - Extrair **estados** (loading / erro / vazio / sucesso)
3. Para cada widget compartilhado (`presentation/widgets/**`) e
   `main.dart`: mapear navegação (rotas, `AdaptiveScaffold`, destinos).
4. Para cada repositório (`data/repositories/**`): mapear validações e
   bloqueios (isso é o que a tela **deveria** comunicar).

### Fase 3 — Cruzamento e detecção (autônoma)

Aplicar as duas checklists abaixo. Cada item disparado = 1 achado com
evidência.

#### Checklist A — Buracos funcionais (tela × DRS)

Para cada tela, verificar:

- [ ] Tela exibe entidade mas **não oferece** ação de CRUD prevista no RF
      (ex: lista mostra "nenhum motorista vinculado" sem CTA para vincular)
- [ ] Ação crítica (baixa de parcela, vincular motorista, quitar tributo)
      a **>2 toques** do Dashboard
- [ ] Ação permitida **sem validar regra de negócio** do DRS
      (ex: vincular motorista a veículo Inativo/Em Manutenção)
- [ ] Regra implementada **só no repositório**, sem feedback visual na tela
      (usuário tenta, falha, não entende por quê)
- [ ] **Estado vazio** ("nenhum X") sem CTA para resolver
- [ ] Formulário **sem validação** de campo obrigatório do DRS
      (ex: CPF 11 dígitos, placa única, categoria CNH)
- [ ] Fluxo de importação **sem pré-visualização** ou sem decisão
      ignorar-vs-atualizar
- [ ] Ação destrutiva (excluir veículo/motorista) **sem confirmação**
- [ ] Formulário com dados não salvos **sem `PopScope`** / confirmação de saída
- [ ] RF/RN do DRS **sem tela ou ação correspondente** (órfão)
- [ ] Sinalização exigida pelo DRS **ausente** (ex: seletor de motorista
      sem badge de CNH/tóxico vencido)
- [ ] Ação oferecida em estado que a regra proíbe (ex: botão habilitado
      para veículo inativo)

#### Checklist B — Navegação & UX (leve/flexível)

- [ ] `Navigator.push(MaterialPageRoute(...))` inline em vez de rota nomeada
- [ ] `AdaptiveScaffold` com lógica duplicada nas telas (deveria centralizar)
- [ ] Tela sem estado padronizado de **loading / erro / vazio**
- [ ] Ação primária **escondida** em menu/engrenagem
- [ ] Falta de **atalho contextual** (ex: Dashboard → parcela vencida →
      baixa direta)
- [ ] Lista que muda **sem `RefreshIndicator`**
- [ ] Sem `SafeArea` / quebra em **tablet** (mestre-detalhe não usado
      quando deveria)
- [ ] `setState` pesado em tela com dados assíncronos (deveria usar
      `FutureBuilder`/`StreamBuilder`)
- [ ] Transição pesada / rebuild desnecessário em navegação
- [ ] Rota sem tratamento de **deep link** quando o DRS prevê expansão

> A skill pode estender as checklists com itens específicos do stack
> detectado, mas **não pode remover** os itens acima.

### Fase 4 — Relatório

Gerar em markdown, com **duas seções obrigatórias** e priorização
**P0/P1/P2**:

- **P0** — quebra fluxo, ação crítica inacessível, regra de negócio
  violável, dado incorreto exibido
- **P1** — atrito relevante, ação a >2 toques, estado vazio sem CTA,
  anti-padrão de navegação
- **P2** — cosmético, consistência, melhoria incremental

#### Seção A — Buracos de Fluxo (funcional)

| ID | Tela | O que é mostrado | O que falta (ação/info) | Regra do DRS violada/ausente | Evidência (arquivo:linha) | Impacto | Prioridade | Prompt sugerido |
|----|------|------------------|--------------------------|------------------------------|---------------------------|---------|------------|-----------------|
| A1 | ...  | ...              | ...                      | RF03 / RN02                  | `veiculo_detail_screen.dart:142` | ... | P0 | (ver abaixo) |

#### Seção B — Navegação & UX

| ID | Tela | Anti-padrão | Impacto (toques/perf) | Sugestão | Evidência | Prioridade | Prompt sugerido |
|----|------|-------------|------------------------|----------|-----------|------------|-----------------|
| B1 | ...  | ...         | ...                    | ...      | ...       | P1         | (ver abaixo) |

#### Seção C — Requisitos órfãos

Lista de RF/RN do DRS **sem tela ou ação correspondente** no código.
Formato: `RFxx — descrição — status: sem tela / sem ação / parcial`.

#### Rodapé do relatório

- Data da varredura
- Docs usados (caminhos + versão/data)
- Escopo de código varrido
- Itens **não localizados** (declarar explicitamente em vez de omitir)
- Limitações (ex: não foi possível inferir X)

### Fase 5 — Prompts de implementação

Para cada achado P0 e P1, gerar um **prompt autocontido**, um por melhoria,
no formato:

