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
- # MEMÓRIA TÉCNICA DO PROJETO — GESTÃO DE FROTAS (OFFLINE-FIRST)

## 1. Visão Geral e Stack Tecnológica
- **Aplicação:** Sistema de Gestão de Frotas, Motoristas, Vínculos e Obrigações Financeiras/Tributárias.
- **Framework:** Flutter 3.x / Dart (Material 3, localização `pt_BR`).
- **Persistência:** 100% Local / Offline-First via **SQLite** (`sqflite`), arquivo `gestao_frotas.db` (versão atual: `2`).
- **Build & CI/CD:** GitHub Actions (`.github/workflows/build-apk.yml`). O repositório **não versiona** a pasta `android/`; ela é gerada em tempo de compilação e configurada pelo script Python `scripts/config_android.py` (permissões, `compileSdk = 36`, `targetSdk = 36` e `coreLibraryDesugaring`).

## 2. Estrutura de Diretórios (`lib/`)
- `lib/main.dart`: Inicialização do `intl`, abertura do banco SQLite, pré-carregamento síncrono de `ConfiguracaoRepository` em memória, inicialização de notificações locais e navegação adaptativa (`AdaptiveScaffold` com recarga reativa via `_versaoRecarga`).
- `lib/core/services/`:
  - `cnh_qr_parser_service.dart`: Extração via Expressões Regulares (Regex) de CPF (11 dígitos), Nome, Categoria e Data de Validade a partir do payload do QR Code da CNH física ou CNH Digital (CDT).
  - `csv_backup_service.dart`: Importação inteligente de CSV/JSON com políticas de duplicidade (`ignoreDuplicates` e `updateExisting`) e exportação/restauração de backup completo `.json`.
  - `notification_service.dart`: Agendamento de alertas locais (`flutter_local_notifications`).
- `lib/core/utils/`:
  - `date_helper.dart`: Formatação ISO (`YYYY-MM-DD`), timestamps e cálculo de vencimentos/semáforo.
  - `validators.dart`: Validação matemática de CPF, limpeza (`limparCpf`) e máscara (`formatarCpf`).
- `lib/data/database/database_helper.dart`: Singleton `DatabaseHelper.instance` gerenciando as 6 tabelas SQLite, chaves estrangeiras (`PRAGMA foreign_keys = ON`) e migrações (`onUpgrade`).
- `lib/data/models/`: Modelos imutáveis com `toMap()`, `fromMap()` e `copyWith()` (`VeiculoModel`, `MotoristaModel`, `VinculoModel`, `TributoModel`, `TributoParcelaModel`).
- `lib/data/repositories/`:
  - `configuracao_repository.dart`: Persistência da tabela `configuracoes_conformidade` (`id = 1`) e cache estático `ConfiguracaoRepository.atual`.
  - `veiculo_repository.dart`, `motorista_repository.dart`, `vinculo_repository.dart`, `tributo_repository.dart`.
- `lib/presentation/screens/`:
  - `dashboard/dashboard_screen.dart`: Visão geral de frota, indicadores financeiros e alertas de vencimento.
  - `veiculos/veiculos_screen.dart`: Listagem, cadastro e detalhes de veículos.
  - `motoristas/motoristas_screen.dart`, `motorista_form_screen.dart` (com máscara de CPF e leitura de QR Code) e `cnh_scanner_screen.dart` (câmera via `mobile_scanner`).
  - `financeiro/financeiro_screen.dart`: Controle de tributos (IPVA, Licenciamento, Seguro, etc.) e parcelas.
  - `config/import_export_screen.dart`: Configurações de Parâmetros de Conformidade, Importação CSV e Backup/Restauração JSON.
- `lib/presentation/widgets/`:
  - `adaptive_scaffold.dart`: Barra de navegação responsiva (BottomNavigationBar / NavigationRail).
  - `parametros_conformidade_card.dart`: Card interativo para configuração dinâmica de prazos de alerta, tolerância de CNH, categorias de toxicológico e trava de vínculo.

## 3. Decisões Arquiteturais Consolidada
1. **Cache Síncrono de Conformidade:** `ConfiguracaoRepository.atual` mantém os parâmetros em memória desde o `main()` para que validações de UI (`_exigeToxicologico`) e regras de negócio operem sem latência assíncrona.
2. **Injeção de Manifest via Python:** Qualquer nova permissão Android (ex.: `android.permission.CAMERA`) deve ser inserida exclusivamente em `scripts/config_android.py`, mantendo o repositório limpo sem arquivos nativos gerados.
3. **Integridade Referencial:** Exclusão de veículo propaga `ON DELETE CASCADE` para vínculos e tributos; exclusão de motorista possui `ON DELETE RESTRICT` enquanto houver vínculo registrado.
4. # MEMÓRIA TÉCNICA DO PROJETO — GESTÃO DE FROTAS (OFFLINE-FIRST)

## 1. Visão Geral e Stack Tecnológica
- **Aplicação:** Sistema de Gestão de Frotas, Motoristas, Vínculos e Obrigações Financeiras/Tributárias.
- **Framework:** Flutter 3.x / Dart (Material 3, localização `pt_BR`).
- **Persistência:** 100% Local / Offline-First via **SQLite** (`sqflite`), arquivo `gestao_frotas.db` (versão atual: `2`).
- **Bibliotecas Principais:**
  - `sqflite` & `path`: Persistência relacional local.
  - `mobile_scanner: ^6.0.2`: Leitura de QR Code via câmera nativa (CameraX + MLKit).
  - `wakelock_plus: ^1.2.8`: Mantém a tela ativa durante o escaneamento da CNH.
  - `flutter_local_notifications`: Alertas locais agendados.
  - `intl`: Formatação de datas e moedas em `pt_BR`.
- **Build & CI/CD:** GitHub Actions (`.github/workflows/build-apk.yml`). O repositório **não versiona** a pasta `android/`; ela é gerada em tempo de compilação e configurada pelo script Python `scripts/config_android.py` (permissões, `compileSdk = 36`, `targetSdk = 36`, `coreLibraryDesugaring`, dependência empacotada `com.google.mlkit:barcode-scanning:17.3.0` e regras `proguard-rules.pro` para o build Release).

## 2. Estrutura de Diretórios (`lib/`)
- `lib/main.dart`: Inicialização do `intl`, abertura do banco SQLite, pré-carregamento síncrono de `ConfiguracaoRepository` em memória, inicialização de notificações locais e navegação adaptativa (`AdaptiveScaffold` com recarga reativa via `_versaoRecarga`).
- `lib/core/services/`:
  - `cnh_qr_parser_service.dart`: Extração de CPF (11 dígitos), Nome, Categoria e Data de Validade a partir do payload do QR Code da CNH física (binário compactado em **Zlib / padrão VIO-SERPRO** via `rawBytes`) ou CNH Digital (CDT).
  - `csv_backup_service.dart`: Importação inteligente de CSV/JSON com políticas de duplicidade (`ignoreDuplicates` e `updateExisting`) e exportação/restauração de backup completo `.json`.
  - `notification_service.dart`: Agendamento de alertas locais (`flutter_local_notifications`).
- `lib/core/utils/`:
  - `date_helper.dart`: Formatação ISO (`YYYY-MM-DD`), timestamps e cálculo de vencimentos/semáforo.
  - `validators.dart`: Validação matemática de CPF, limpeza (`limparCpf`) e máscara (`formatarCpf`).
- `lib/data/database/database_helper.dart`: Singleton `DatabaseHelper.instance` gerenciando as 6 tabelas SQLite, chaves estrangeiras (`PRAGMA foreign_keys = ON`) e migrações (`onUpgrade`).
- `lib/data/models/`: Modelos imutáveis com `toMap()`, `fromMap()` e `copyWith()` (`VeiculoModel`, `MotoristaModel`, `VinculoModel`, `TributoModel`, `TributoParcelaModel`).
- `lib/data/repositories/`:
  - `configuracao_repository.dart`: Persistência da tabela `configuracoes_conformidade` (`id = 1`) e cache estático `ConfiguracaoRepository.atual`.
  - `veiculo_repository.dart`, `motorista_repository.dart`, `vinculo_repository.dart`, `tributo_repository.dart`.
- `lib/presentation/screens/`:
  - `dashboard/dashboard_screen.dart`: Visão geral de frota, indicadores financeiros e alertas de vencimento.
  - `veiculos/veiculos_screen.dart`: Listagem, cadastro e detalhes de veículos.
  - `motoristas/motoristas_screen.dart`, `motorista_form_screen.dart` (com máscara de CPF e leitura de QR Code) e `cnh_scanner_screen.dart` (câmera via `mobile_scanner`, zoom deslizante, lanterna, trava de retrato, inversão opcional e `wakelock_plus`).
  - `financeiro/financeiro_screen.dart`: Controle de tributos (IPVA, Licenciamento, Seguro, etc.) e parcelas.
  - `config/import_export_screen.dart`: Configurações de Parâmetros de Conformidade, Importação CSV e Backup/Restauração JSON.
- `lib/presentation/widgets/`:
  - `adaptive_scaffold.dart`: Barra de navegação responsiva (BottomNavigationBar / NavigationRail).
  - `parametros_conformidade_card.dart`: Card interativo para configuração dinâmica de prazos de alerta, tolerância de CNH, categorias de toxicológico e trava de vínculo.

## 3. Decisões Arquiteturais Consolidadas
1. **Cache Síncrono de Conformidade:** `ConfiguracaoRepository.atual` mantém os parâmetros em memória desde o `main()` para que validações de UI (`_exigeToxicologico`) e regras de negócio operem sem latência assíncrona.
2. **Decodificação Binária Zlib da CNH:** Como o QR Code da CNH física utiliza compressão Zlib (assinaturas `0x78 0x9C` / `0x78 0xDA`), o scanner captura tanto `rawValue` quanto `raw
3. # MEMÓRIA TÉCNICA DO PROJETO — GESTÃO DE FROTAS (OFFLINE-FIRST)

## 1. Visão Geral e Stack Tecnológica
- **Aplicação:** Sistema de Gestão de Frotas, Motoristas, Vínculos e Obrigações Financeiras/Tributárias, otimizado para **tablet Android de 11 polegadas em modo paisagem** e smartphones.
- **Framework:** Flutter 3.x / Dart (Material 3, localização `pt_BR`).
- **Persistência:** 100% Local / Offline-First via **SQLite** (`sqflite`), arquivo `gestao_frotas.db` (versão atual: `2`).
- **Bibliotecas Principais:**
  - `sqflite` & `path`: Persistência relacional local.
  - `google_mlkit_text_recognition: ^0.14.0`: Leitura OCR offline de texto impresso na CNH física e prints da CNH Digital (CDT).
  - `image_picker: ^1.1.2`: Captura de foto via câmera nativa ou seleção de imagem/print na galeria.
  - `flutter_local_notifications`: Alertas locais agendados.
  - `intl`: Formatação de datas e moedas em `pt_BR`.
- **Build & CI/CD:** GitHub Actions (`.github/workflows/build-apk.yml`). A pasta `android/` não é versionada; é gerada no build e configurada automaticamente por `scripts/config_android.py` (`compileSdk = 36`, `targetSdk = 36`, `coreLibraryDesugaring`, empacotamento offline `com.google.mlkit:text-recognition:16.0.1`, regras `proguard-rules.pro` e desativação de `lintVitalAnalyzeRelease` para evitar bug de `List.removeLast()` no JDK 17).

## 2. Estrutura de Diretórios (`lib/`)
- `lib/main.dart`: Inicialização do `intl`, abertura do banco SQLite, pré-carregamento síncrono de `ConfiguracaoRepository` em memória, inicialização de notificações locais e navegação adaptativa (`AdaptiveScaffold` com recarga reativa via `_versaoRecarga`).
- `lib/core/services/`:
  - `cnh_ocr_service.dart`: Extração offline via OCR (`TextRecognizer`) de CPF (11 dígitos validados), Nome Completo, Categoria (ignorando cabeçalhos fixos `ACC A B C D E`) e Data de Validade da CNH a partir de foto ou print da CDT.
  - `csv_backup_service.dart`: Importação inteligente de CSV/JSON com políticas de duplicidade (`ignoreDuplicates` e `updateExisting`) e exportação/restauração de backup completo `.json`.
  - `relatorio_service.dart`: Geração e exportação de relatórios financeiros e de IPVA (PDF, WhatsApp e E-mail).
  - `notification_service.dart`: Agendamento de alertas locais (`flutter_local_notifications`).
- `lib/core/utils/`:
  - `date_helper.dart`: Formatação ISO (`YYYY-MM-DD`), timestamps e cálculo de vencimentos/semáforo.
  - `validators.dart`: Validação matemática de CPF, limpeza (`limparCpf`) e máscara (`formatarCpf`).
- `lib/data/database/database_helper.dart`: Singleton `DatabaseHelper.instance` gerenciando as 6 tabelas SQLite, chaves estrangeiras (`PRAGMA foreign_keys = ON`) e migrações (`onUpgrade`).
- `lib/data/models/`: Modelos imutáveis com `toMap()`, `fromMap()` e `copyWith()` (`VeiculoModel`, `MotoristaModel`, `VinculoModel`, `TributoModel`, `TributoParcelaModel`, `AlertaItemModel`).
- `lib/data/repositories/`:
  - `configuracao_repository.dart`: Persistência da tabela `configuracoes_conformidade` (`id = 1`) e cache estático `ConfiguracaoRepository.atual`.
  - `dashboard_repository.dart`, `veiculo_repository.dart`, `motorista_repository.dart`, `vinculo_repository.dart`, `tributo_repository.dart`.
- `lib/presentation/screens/`:
  - `dashboard/dashboard_screen.dart`: Visão geral de frota, semáforo de urgência, **filtros rápidos por categoria** (`Todos`, `Tacógrafo`, `Vistoria`, `Toxicológico`, `CNH`, `Tributos`) e modal de detalhes responsivo com `useSafeArea`.
  - `veiculos/veiculos_screen.dart`: Listagem, cadastro e detalhes de veículos.
  - `motoristas/motoristas_screen.dart` e `motorista_form_screen.dart` (layout responsivo `maxWidth: 760`, máscara de CPF e botões diretos **Fotografar CNH** e **Galeria / Print CDT** via OCR).
  - `financeiro/financeiro_screen.dart`: Controle de tributos e parcelas com modal de relatórios responsivo (`isScrollControlled`, `useSafeArea` e `SingleChildScrollView`).
  - `config/import_export_screen.dart`: Parâmetros de Conformidade, Importação CSV e Backup/Restauração JSON.
- `lib/presentation/widgets/`:
  - `adaptive_scaffold.dart`: Barra de navegação responsiva (`NavigationRail` em tablet/paisagem e `NavigationBar` em celular).
  - `parametros_conformidade_card.dart`: Configuração dinâmica de prazos de alerta, tolerância de CNH, categorias de toxicológico e trava de vínculo.

## 3. Decisões Arquiteturais Consolidadas
1. **Substituição de QR Code por OCR da Frente da CNH:** O QR Code físico da CNH (1,8 cm, padrão VIO/SERPRO criptografado) mostrou-se inviável em tablet de 11". O fluxo foi consolidado em OCR offline (`CnhOcrService`) sobre foto da frente da CNH ou print da CNH Digital (CDT).
2. **Responsividade para Tablet 11" em Paisagem:** Todos os `showModalBottomSheet` utilizam `isScrollControlled: true`, `useSafeArea: true`, `SafeArea` e `SingleChildScrollView` com recuo combinado (`viewInsets.bottom + viewPadding.bottom`) para evitar cortes na barra de navegação inferior do Android.
3. **Cache Síncrono de Conformidade:** `ConfiguracaoRepository.atual` mantém os parâmetros em memória desde o `main()` para validações imediatas sem latência assíncrona.
4. **Build Android Automatizado via Python (`scripts/config_android.py`):** Injeta permissões, empacota `com.google.mlkit:text-recognition:16.0.1`, cria `proguard-rules.pro` e desabilita `checkReleaseBuilds` do Lint no app e subprojetos (contornando incompatibilidade do Android Lint com JDK 17).
5. MEMÓRIA TÉCNICA DO PROJETO — GESTÃO DE FROTAS (OFFLINE-FIRST)

1. Visão Geral e Stack Tecnológica

Aplicação: Sistema de Gestão de Frotas, Motoristas, Vínculos e Obrigações Financeiras/Tributárias, otimizado para tablet Android de 11 polegadas em modo paisagem e smartphones.

Framework: Flutter 3.x / Dart (Material 3, localização pt_BR).

Persistência: 100% Local / Offline-First via SQLite (sqflite), arquivo gestao_frotas.db (versão atual: 3).

Bibliotecas Principais:

sqflite & path: Persistência relacional local com migrações incrementais (onUpgrade).

google_mlkit_text_recognition: ^0.14.0: Leitura OCR offline de texto impresso na CNH física e prints da CNH Digital (CDT).

image_picker: ^1.1.2: Captura de foto via câmera nativa ou seleção de imagem/print na galeria.

csv & file_picker: Importação inteligente de planilhas .csv e arquivos .json.

flutter_local_notifications: Alertas locais agendados.

intl: Formatação de datas e moedas em pt_BR.

Build & CI/CD: GitHub Actions (.github/workflows/build-apk.yml). A pasta android/ não é versionada; é gerada no build e configurada automaticamente por scripts/config_android.py (compileSdk = 36, targetSdk = 36, coreLibraryDesugaring, empacotamento offline com.google.mlkit:text-recognition:16.0.1, regras proguard-rules.pro e desativação de lintVitalAnalyzeRelease para evitar bug de List.removeLast() no JDK 17).

2. Estrutura de Diretórios (lib/)

lib/main.dart: Inicialização do intl, abertura do banco SQLite, pré-carregamento síncrono de ConfiguracaoRepository em memória, inicialização de notificações locais e navegação adaptativa (AdaptiveScaffold com recarga reativa via _versaoRecarga).

lib/core/services/:

cnh_ocr_service.dart: Extração offline via OCR (TextRecognizer) de CPF (11 dígitos validados), Nome Completo, Categoria (ignorando cabeçalhos fixos ACC A B C D E) e Data de Validade da CNH a partir de foto ou print da CDT.

csv_backup_service.dart: Importação inteligente de CSV/JSON com detecção de cabeçalho dinâmico (suportando planilhas complementares com linha de metadados), políticas de duplicidade (ignoreDuplicates e updateExisting preservando campos operacionais existentes) e exportação/restauração de backup completo .json (versao_schema: 3).

relatorio_service.dart: Geração e exportação de relatórios financeiros e de IPVA (PDF, WhatsApp e E-mail).

notification_service.dart: Agendamento de alertas locais (flutter_local_notifications).

lib/core/utils/:

date_helper.dart: Formatação ISO (YYYY-MM-DD), timestamps e cálculo de vencimentos/semáforo.

validators.dart: Validação matemática de CPF, limpeza (limparCpf), máscara (formatarCpf) e normalização de placas (normalizarPlaca).

lib/data/database/database_helper.dart: Singleton DatabaseHelper.instance gerenciando as 6 tabelas SQLite, chaves estrangeiras (PRAGMA foreign_keys = ON) e migrações (v1 -> v2 -> v3).

lib/data/models/: Modelos imutáveis com toMap(), fromMap() e copyWith():

VeiculoModel: Inclui capacidade (INTEGER), valorVenal (REAL), ufEmplacamento (TEXT) e getters calculados anosDeUso e textoAnosDeUso.

MotoristaModel, VinculoModel, TributoModel, TributoParcelaModel, AlertaItemModel.

lib/data/repositories/:

configuracao_repository.dart: Persistência da tabela configuracoes_conformidade (id = 1) e cache estático ConfiguracaoRepository.atual.

dashboard_repository.dart, veiculo_repository.dart, motorista_repository.dart, vinculo_repository.dart, tributo_repository.dart.

lib/presentation/screens/:

dashboard/dashboard_screen.dart: Visão geral de frota, semáforo de urgência, filtros rápidos por categoria (Todos, Tacógrafo, Vistoria, Toxicológico, CNH, Tributos) e modal de detalhes responsivo com useSafeArea.

veiculos/veiculos_screen.dart, veiculo_form_screen.dart e veiculo_detail_screen.dart: Suporte às categorias de frota (MISTO CAMIONETA, PAS/MICROONIB, PAS/ONIBUS, PASSAGEIRO MICROONIBUS, PASSAGEIRO ONIBUS, RESERVA, entre outras), filtro por categoria na listagem, painel mestre-detalhe para tablet e exibição de capacidade, valor venal, UF e anos de uso.

motoristas/motoristas_screen.dart e motorista_form_screen.dart (layout responsivo maxWidth: 760, máscara de CPF e botões diretos Fotografar CNH e Galeria / Print CDT via OCR).

financeiro/financeiro_screen.dart: Controle de tributos e parcelas com modal de relatórios responsivo (isScrollControlled, useSafeArea e SingleChildScrollView).

config/import_export_screen.dart: Parâmetros de Conformidade, Importação CSV e Backup/Restauração JSON.

lib/presentation/widgets/:

adaptive_scaffold.dart: Barra de navegação responsiva (NavigationRail em tablet/paisagem e NavigationBar em celular).

parametros_conformidade_card.dart: Configuração dinâmica de prazos de alerta, tolerância de CNH, categorias de toxicológico e trava de vínculo.

3. Decisões Arquiteturais Consolidadas

Substituição de QR Code por OCR da Frente da CNH: O QR Code físico da CNH (1,8 cm, padrão VIO/SERPRO criptografado) mostrou-se inviável em tablet de 11". O fluxo foi consolidado em OCR offline (CnhOcrService) sobre foto da frente da CNH ou print da CNH Digital (CDT).

Enriquecimento do Cadastro de Veículos (SQLite v3): Migração não destrutiva (ALTER TABLE veiculos) adicionando capacidade, valor_venal e uf_emplacamento, além do cálculo dinâmico de tempo de uso (anosDeUso) a partir do ano de fabricação.

Importação Inteligente e Não Destrutiva de Planilhas: O CsvBackupService aceita planilhas complementares (como atualização de capacidade, valor venal e estado por placa) sem sobrescrever modelo, vistoria ou validade de tacógrafo já cadastrados quando a planilha externa não contém essas colunas.

Responsividade para Tablet 11" em Paisagem: Todos os showModalBottomSheet utilizam isScrollControlled: true, useSafeArea: true, SafeArea e SingleChildScrollView com recuo combinado (viewInsets.bottom + viewPadding.bottom) para evitar cortes na barra de navegação inferior do Android.

Cache Síncrono de Conformidade: ConfiguracaoRepository.atual mantém os parâmetros em memória desde o main() para validações imediatas sem latência assíncrona.

Build Android Automatizado via Python (scripts/config_android.py): Injeta permissões, empacota com.google.mlkit:text-recognition:16.0.1, cria proguard-rules.pro e desabilita checkReleaseBuilds do Lint no app e subprojetos.

### De Onde Paramos
- As alterações de layout em `VeiculoDetailScreen`, itens clicáveis com atualização de status em `DashboardScreen`, detalhes e alteração de status em `MotoristasScreen` e relatórios no `FinanceiroScreen` foram aplicadas e o build/compilação obteve êxito.
- Próximo passo imediato: consolidar os registros finais em `documentacao.md`, `arquitetura.md` e `DRS.md` e seguir com eventuais refinamentos finais ou testes no dispositivo/APK.
