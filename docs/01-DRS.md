### 3. `docs/DRS.md`

```markdown
# DOCUMENTO DE REQUISITOS DE SOFTWARE (DRS) — GESTÃO DE FROTAS

## 1. Requisitos Funcionais (RF)

### Módulo 1: Dashboard Gerencial e Filtros Rápidos
- **RF01:** Exibir indicadores consolidados de frota (total de veículos e motoristas), resumo financeiro (Pago, A Pagar, Vencido) e cartões interativos de urgência (**Crítico**, **Atenção**, **Em Dia**).
- **RF02:** Disponibilizar botões de filtro rápido por categoria (**Todos**, **Tacógrafo**, **Vistoria**, **Toxicológico**, **CNH**, **Tributos**) acima da lista de **Próximos Vencimentos**, exibindo a contagem dinâmica de registros por categoria e permitindo atualização direta da validade ou baixa de parcela ao tocar no item.

### Módulo 2: Gestão de Veículos
- **RF03:** Cadastrar, editar, listar e excluir veículos contendo placa (única), modelo, ano, tipo, status, data de vistoria e validade opcional de tacógrafo.
- **RF04:** Exibir histórico e situação documental/tributária vinculada a cada veículo.

### Módulo 3: Gestão de Motoristas e Automação CNH via OCR
- **RF05:** Cadastrar, editar, listar e excluir motoristas com validação matemática de CPF único (11 dígitos) e formatação automática (`000.000.000-00`).
- **RF06:** Exigir data de validade do Exame Toxicológico automaticamente quando a categoria da CNH do motorista estiver configurada nos parâmetros de conformidade (padrão: `C`, `D`, `E`).
- **RF07:** Permitir o preenchimento automatizado do formulário de motorista por meio de **OCR offline** a partir da foto da frente da CNH física ou print da Carteira Digital de Trânsito (CDT) na galeria, extraindo Nome, CPF, Categoria e Validade da CNH.

### Módulo 4: Vínculos Operacionais
- **RF08:** Vincular motoristas ativos a veículos operacionais com registro de data de início e encerramento (`ativo = 1` ou `0`).
- **RF09:** Validar a conformidade documental (CNH dentro da validade + tolerância configurada e Exame Toxicológico válido) antes de efetivar o vínculo.

### Módulo 5: Controle Financeiro e Tributário
- **RF10:** Registrar tributos por veículo e ano de exercício (IPVA, Licenciamento, DPVAT/Seguro, etc.) com desmembramento automático em parcelas.
- **RF11:** Permitir baixa (pagamento) individual de parcelas e emissão/exportação de relatórios financeiros e de IPVA (PDF, WhatsApp, E-mail).

### Módulo 6: Parâmetros de Conformidade e Portabilidade de Dados
- **RF12:** Permitir ao gestor configurar dinamicamente sem recompilação:
  - Prazo de **Alerta Amarelo** (antecedência em dias);
  - Prazo de **Alerta Crítico/Vermelho** (antecedência em dias);
  - **Dias de Tolerância** após o vencimento da CNH (ex.: `0` para bloqueio imediato ou `30` dias conforme CTB);
  - **Categorias de CNH** que exigem exame toxicológico (`A`, `B`, `C`, `D`, `E`);
  - Regra de **Bloqueio de Vínculo** quando houver documento vencido.
- **RF13:** Importar planilhas `.csv` com detecção automática de entidade e política configurável de duplicidade (`Ignorar duplicados` ou `Atualizar existentes`), além de exportar e restaurar backup completo em `.json`.

## 2. Regras de Negócio (RN)
- **RN01 (Unicidade):** Não é permitido cadastrar dois veículos com a mesma placa nem dois motoristas com o mesmo CPF.
- **RN02 (Conformidade Dinâmica):** As regras de exigência de exame toxicológico e prazos de alerta obedecem exclusivamente ao registro único (`id = 1`) da tabela `configuracoes_conformidade`.
- **RN03 (Integridade de Vínculo):** Motoristas com vínculos registrados não podem ser excluídos diretamente (`ON DELETE RESTRICT`), devendo ser inativados para preservação de histórico.
- **RN04 (Política de Duplicados na Importação):** Durante importações CSV/JSON, registros já existentes pela chave natural (Placa ou CPF) são ignorados ou sobrescritos conforme escolha explícita do operador na tela de Configurações.

## 3. Requisitos Não Funcionais (RNF)
- **RNF01 (Operação Offline):** Todas as funcionalidades de consulta, cadastro, leitura OCR da CNH (com modelo MLKit empacotado) e validação devem operar 100% sem conexão com a internet.
- **RNF02 (Adaptação para Tablet 11" Paisagem):** Interfaces, formulários e janelas modais devem respeitar as áreas seguras (`SafeArea` / `viewPadding`) e rolagem interna, evitando corte de botões em telas horizontais.
- **RNF03 (Compatibilidade Android):** Compatível com Android SDK 36 (`compileSdk 36` / `targetSdk 36`) com desugaring habilitado e regras ProGuard/R8 configuradas para builds Release.
