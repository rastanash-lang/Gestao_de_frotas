# Skill de Memória e Sincronização Documental (`skill.md` / `memoria.md`)

## Propósito

Garantir que toda alteração feita na aplicação, nos dados, nas regras de negócio ou na arquitetura do projeto Gestão de Frotas seja registrada e sincronizada nos arquivos Markdown de referência (`documentacao.md`, `arquitetura.md` e `DRS.md`, quando aplicável), permitindo iniciar novos chats sem perder contexto nem repetir explicações.

## Gatilhos de Ativação

Esta habilidade deve ser ativada sempre que:

- O usuário invocar explicitamente a `skill.md` ou citar os arquivos de configuração/documentação (`documentacao.md`, `arquitetura.md`, `DRS.md`).
- Houver modificação de código, banco de dados, telas, serviços, fluxos de importação/exportação, build/CI ou regras de negócio.
- O usuário pedir resumo do estado atual, ponto de parada ou preparação de handoff para outro chat.

## Regra de Atualização dos Arquivos `.md` Envolvidos

Sempre que ocorrer uma alteração na aplicação, avalie e atualize os arquivos impactados:

### `documentacao.md` (Memória Operacional e Estado Atual)

- Registre o que foi implementado, corrigido ou validado na sessão.
- Mantenha a seção **"De Onde Paramos"** clara, objetiva e atualizada com os próximos passos imediatos.
- Liste os arquivos tocados e o status de funcionamento/testes.

### `arquitetura.md` (Estrutura Técnica, Schema e Convenções)

- Atualize sempre que houver mudança na stack, dependências, estrutura de pastas, tabelas/colunas do SQLite, relacionamentos, telas, contratos de serviços ou decisões técnicas (ex.: ajustes no `FilePicker`, parser CSV/JSON, repos).

### `DRS.md` (Documento de Requisitos do Sistema / Regras de Negócio)

- Atualize sempre que a alteração criar, modificar ou esclarecer requisitos funcionais, não funcionais ou regras de negócio (ex.: regras de validação, duplicidade, campos obrigatórios/opcionais como `telefone` e `validade_cnh`, ordem de importação com chaves estrangeiras, alertas de 30/15/7 dias, baixa de parcelas).

## Protocolo em Novo Chat

Quando o usuário iniciar um novo chat chamando esta skill e citando os arquivos `.md`:

1. Leia e consolide o estado de `documentacao.md`, `arquitetura.md` e `DRS.md` (se presente).
2. Confirme em poucas linhas:
   - O que já está pronto e funcional;
   - Onde paramos exatamente;
   - Qual é o próximo passo sugerido.

Ao realizar novas alterações na conversa, entregue o código completo dos arquivos modificados e atualize também os arquivos `.md` afetados para manter a memória sincronizada entregue também sempre as novas atualizações dos `.md` por escrito e pronto para serem copiados.

---

## Registro de Memória Operacional — Gestão de Frotas

### Convenções de Trabalho na Sessão
- Sempre entregar o **código completo** ao modificar ou gerar arquivos.
- Como não há acesso direto ao sistema de arquivos local para gravar nos `.md`, fornecer sempre o conteúdo completo dos arquivos `.md` para salvamento local.
  

### Arquivos Tocados e Status Nesta Sessão
- `lib/presentation/screens/motoristas/motorista_form_screen.dart`: máscara `000.000.000-00`, limite estrito de 11 dígitos e preservação da posição do cursor — aplicado pelo usuário, aguardando confirmação de compilação.
- `lib/presentation/screens/veiculos/veiculo_detail_screen.dart`: sinalização visual no seletor de motoristas ativos (CNH vencida, toxicológico vencido nas categorias C, D e E, e vínculo ativo em outro veículo), mantendo a validação/bloqueio definitivo em `VinculoRepository` — aplicado pelo usuário, aguardando confirmação de compilação.
- `lib/core/services/csv_backup_service.dart` e `lib/presentation/screens/config/import_export_screen.dart`: estrutura para política de duplicados na importação (RN04: ignorar duplicados vs. atualizar existentes), normalização com zero à esquerda e validação transacional de chaves estrangeiras — aplicado pelo usuário, aguardando confirmação de compilação e eventual ajuste de integração com o código original do repositório.

### De Onde Paramos
- As alterações geradas foram aplicadas e a compilação está em andamento/aguardando retorno.
- **Próximo passo imediato:** verificar o resultado da compilação e, caso ocorra algum erro ou conflito de integração, colar aqui para correção no arquivo completo e atualização dos `.md`.
