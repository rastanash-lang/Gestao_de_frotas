Arquivos atualizados:

lib/core/services/csv_backup_service.dart: leitura resiliente (path / bytes), remoção de BOM (\uFEFF) e \r\n, detecção de separador (; ou ,), mapeamento dinâmico por nome de coluna com fallback por índice, normalização de células vazias/null/NaN e preservação do id vindo do CSV.

lib/presentation/screens/config/import_export_screen.dart: tratamento de cancelamento de seleção com SnackBar, indicadores de carregamento e remoção de comparações redundantes com null (unnecessary_null_comparison).

lib/data/repositories/veiculo_repository.dart e lib/data/repositories/motorista_repository.dart: suporte ao parâmetro opcional ignorarDuplicadoPorId para evitar conflitos de id em reimportações preservando os UUIDs originais.

2. De Onde Paramos (Ponto de Retomada)

Importação de Veículos e Motoristas via CSV: concluída e funcionando.

Próximos passos pendentes / a validar:

Importação completa das demais entidades relacionadas (vinculos, tributos e tributo_parcelas) ou carga direta via import_por_tabela.json respeitando a ordem de chaves estrangeiras (veiculos e motoristas -> vinculos e tributos -> tributo_parcelas).

Revisão de campos nulos/vazios em motoristas (telefone e validade_cnh) frente às restrições de esquema e regras de negócio.

Validação dos demais fluxos do app (Dashboard, Vínculos, Financeiro/Tributos, Notificações locais de 30/15/7 dias e Exportação/Compilação .apk via GitHub Actions).

3. Como Retomar em um Novo Chat

Em uma nova conversa, você pode anexar ou citar:

skill.md (habilidade de memória e atualização contínua de documentação)

documentacao.md (estado atual, o que funciona e de onde paramos)

arquitetura.md (stack, modelo SQLite, telas e convenções de código)

DRS.md (se aplicável ao requisito ou regra de negócio que será alterada/adicionada)
