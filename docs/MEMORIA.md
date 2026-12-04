# Skill de Memória e Sincronização Documental (skill.md / memoria.md)

## Propósito
Garantir que toda alteração feita na aplicação, nos dados, nas regras de negócio ou na arquitetura do projeto **Gestão de Frotas** seja registrada e sincronizada nos arquivos Markdown de referência (`documentacao.md`, `arquitetura.md` e `DRS.md`, quando aplicável), permitindo iniciar novos chats sem perder contexto nem repetir explicações.

## Gatilhos de Ativação
Esta habilidade deve ser ativada sempre que:
- O usuário invocar explicitamente a `skill.md` ou citar os arquivos de configuração/documentação (`documentacao.md`, `arquitetura.md`, `DRS.md`).
- Houver modificação de código, banco de dados, telas, serviços, fluxos de importação/exportação, build/CI ou regras de negócio.
- O usuário pedir resumo do estado atual, ponto de parada ou preparação de handoff para outro chat.

## Regra de Atualização dos Arquivos .md Envolvidos
Sempre que ocorrer uma alteração na aplicação, avalie e atualize os arquivos impactados:

### `documentacao.md` (Memória Operacional e Estado Atual)
- Registre o que foi implementado, corrigido ou validado na sessão.
- Mantenha a seção "De Onde Paramos" clara, objetiva e atualizada com os próximos passos imediatos.
- Liste os arquivos tocados e o status de funcionamento/testes.

### `arquitetura.md` (Estrutura Técnica, Schema e Convenções)
- Atualize sempre que houver mudança na stack, dependências, estrutura de pastas, tabelas/colunas do SQLite, relacionamentos, telas, contratos de serviços ou decisões técnicas (ex.: ajustes no `FilePicker`, parser CSV/JSON, repositórios).

### `DRS.md` (Documento de Requisitos do Sistema / Regras de Negócio)
- Atualize sempre que a alteração criar, modificar ou esclarecer requisitos funcionais, não funcionais ou regras de negócio (ex.: regras de validação, duplicidade, campos obrigatórios/opcionais como telefone e `validade_cnh`, ordem de importação com chaves estrangeiras, alertas de vencimento, baixa de parcelas e relatórios).

## Protocolo em Novo Chat
Quando o usuário iniciar um novo chat chamando esta skill e citando os arquivos `.md`:
1. Leia e consolide o estado de `documentacao.md`, `arquitetura.md` e `DRS.md` (se presente).
2. Confirme em poucas linhas:
   - O que já está pronto e funcional;
   - Onde paramos exatamente;
   - Qual é o próximo passo sugerido.
3. Ao realizar novas alterações na conversa, entregue o código completo dos arquivos modificados e atualize também os arquivos `.md` afetados para manter a memória sincronizada, entregando sempre as novas atualizações dos `.md` por escrito e prontas para serem copiadas.

---

## Registro de Memória Operacional — Gestão de Frotas

### Convenções de Trabalho na Sessão
- Sempre entregar o código completo ao modificar ou gerar arquivos.
- Como não há acesso direto ao sistema de arquivos local para gravar nos `.md`, fornecer sempre o conteúdo completo ou seções prontas dos arquivos `.md` para salvamento local.

### Arquivos Tocados e Status Nesta Etapa
- `lib/presentation/screens/motoristas/motorista_form_screen.dart`: máscara `000.000.000-00`, limite estrito de 11 dígitos e preservação da posição do cursor — aplicado.
- `lib/presentation/screens/veiculos/veiculo_detail_screen.dart`: sinalização visual no seletor de motoristas ativos, confirmação ao encerrar vínculo e ajuste de layout com `Wrap` / truncamento no título da `AppBar` — validado na compilação.
- `lib/core/services/csv_backup_service.dart` e `lib/presentation/screens/config/import_export_screen.dart`: estrutura para política de duplicados na importação, normalização e validação de chaves estrangeiras — aplicado.
- `lib/presentation/screens/financeiro/financeiro_screen.dart` e `lib/core/services/relatorio_service.dart`: confirmação de pagamento com recarga imediata, botão/chip de **Relatórios** ao lado de `Licenciamento`, relatórios financeiro e de IPVA por motorista, exportação PDF/CSV e compartilhamento por WhatsApp/E-mail — aplicado.
- `lib/presentation/screens/dashboard/dashboard_screen.dart`: itens de **Próximos Vencimentos** clicáveis com detalhes e atualização de status/validade com recarga imediata — validado na compilação.
- `lib/presentation/screens/motoristas/motoristas_screen.dart` e `lib/data/repositories/motorista_repository.dart`: tela/painel de detalhes, histórico de veículos, edição e alteração de status (`Ativo` / `Inativo`) via `MotoristaRepository.atualizar` com aviso quando há vínculo ativo — validado na compilação.
- ### Ajuste de Duplicidade de Relatórios (`import_export_screen.dart`)
- Removido o bloco e os métodos de geração/exportação de relatórios da tela `ImportExportScreen`, mantendo a geração e o compartilhamento de relatórios centralizados no módulo **Financeiro** (`FinanceiroScreen` + `RelatorioService`) e deixando a tela de backup/importação focada apenas em CSV/JSON.

### De Onde Paramos
- As alterações de layout em `VeiculoDetailScreen`, itens clicáveis com atualização de status em `DashboardScreen`, detalhes e alteração de status em `MotoristasScreen` e relatórios no `FinanceiroScreen` foram aplicadas e o build/compilação obteve êxito.
- Próximo passo imediato: consolidar os registros finais em `documentacao.md`, `arquitetura.md` e `DRS.md` e seguir com eventuais refinamentos finais ou testes no dispositivo/APK.
