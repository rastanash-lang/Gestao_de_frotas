import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../database/database_helper.dart';
import '../models/alerta_item_model.dart';
import 'tributo_repository.dart';

class ResumoDashboard {
  final int criticosVermelho; // <= 7 dias ou vencidos
  final int atencaoAmarelo; // 8 a 30 dias
  final int dentroPrazoVerde; // > 30 dias
  final int totalVeiculos;
  final int totalMotoristas;
  final ResumoFinanceiro financeiro;
  final List<AlertaItemModel> alertas;

  const ResumoDashboard({
    required this.criticosVermelho,
    required this.atencaoAmarelo,
    required this.dentroPrazoVerde,
    required this.totalVeiculos,
    required this.totalMotoristas,
    required this.financeiro,
    required this.alertas,
  });
}

class DashboardRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final TributoRepository _tributoRepo = TributoRepository();

  Future<ResumoDashboard> carregarResumo() async {
    final db = await _dbHelper.database;
    final financeiro = await _tributoRepo.obterResumo();

    final veiculosRows = await db.query('veiculos');
    final motoristasRows = await db.query('motoristas');

    final alertas = <AlertaItemModel>[];

    // 1. Alertas de Motoristas (CNH e Exame Toxicológico)
    for (final m in motoristasRows) {
      if ((m['status'] as String?) == 'Inativo') continue;
      final id = m['id'] as String;
      final nome = (m['nome'] as String?) ?? 'Motorista';
      final cat = (m['categoria_cnh'] as String?) ?? '';

      final validadeCnh = m['validade_cnh'] as String?;
      if (validadeCnh != null && validadeCnh.isNotEmpty) {
        final dias = DateHelper.diasRestantes(validadeCnh);
        alertas.add(
          AlertaItemModel(
            id: 'cnh_$id',
            titulo: 'CNH ($cat) — $nome',
            subtitulo: 'Vence em ${DateHelper.isoParaBr(validadeCnh)}',
            dataVencimento: validadeCnh,
            diasRestantes: dias,
            urgencia: DateHelper.calcularUrgencia(validadeCnh),
            categoria: CategoriaAlerta.cnh,
            referenciaId: id,
          ),
        );
      }

      final exigeTox = cat == 'C' || cat == 'D' || cat == 'E';
      final validadeTox = m['validade_toxicologico'] as String?;
      if (exigeTox && validadeTox != null && validadeTox.isNotEmpty) {
        final dias = DateHelper.diasRestantes(validadeTox);
        alertas.add(
          AlertaItemModel(
            id: 'tox_$id',
            titulo: 'Toxicológico — $nome',
            subtitulo: 'CNH $cat • Vence em ${DateHelper.isoParaBr(validadeTox)}',
            dataVencimento: validadeTox,
            diasRestantes: dias,
            urgencia: DateHelper.calcularUrgencia(validadeTox),
            categoria: CategoriaAlerta.toxicologico,
            referenciaId: id,
          ),
        );
      }
    }

    // 2. Alertas de Veículos (Vistoria e Tacógrafo)
    for (final v in veiculosRows) {
      if ((v['status'] as String?) == 'Inativo') continue;
      final id = v['id'] as String;
      final placa = (v['placa'] as String?) ?? '';
      final modelo = (v['modelo'] as String?) ?? '';

      final dataVistoria = v['data_vistoria'] as String?;
      if (dataVistoria != null && dataVistoria.isNotEmpty) {
        final dias = DateHelper.diasRestantes(dataVistoria);
        alertas.add(
          AlertaItemModel(
            id: 'vist_$id',
            titulo: 'Vistoria — $placa ($modelo)',
            subtitulo: 'Vence em ${DateHelper.isoParaBr(dataVistoria)}',
            dataVencimento: dataVistoria,
            diasRestantes: dias,
            urgencia: DateHelper.calcularUrgencia(dataVistoria),
            categoria: CategoriaAlerta.vistoria,
            referenciaId: id,
          ),
        );
      }

      final validadeTac = v['validade_tacografo'] as String?;
      if (validadeTac != null && validadeTac.isNotEmpty) {
        final dias = DateHelper.diasRestantes(validadeTac);
        alertas.add(
          AlertaItemModel(
            id: 'tac_$id',
            titulo: 'Tacógrafo — $placa ($modelo)',
            subtitulo: 'Vence em ${DateHelper.isoParaBr(validadeTac)}',
            dataVencimento: validadeTac,
            diasRestantes: dias,
            urgencia: DateHelper.calcularUrgencia(validadeTac),
            categoria: CategoriaAlerta.tacografo,
            referenciaId: id,
          ),
        );
      }
    }

    // 3. Alertas de Parcelas de Tributos não pagas
    final parcelasRows = await db.rawQuery('''
      SELECT
        tp.id,
        tp.tributo_id,
        tp.numero_parcela,
        tp.valor_parcela,
        tp.data_vencimento,
        tp.status,
        t.tipo_tributo,
        t.ano_exercicio,
        v.placa
      FROM tributo_parcelas tp
      INNER JOIN tributos t ON t.id = tp.tributo_id
      INNER JOIN veiculos v ON v.id = t.veiculo_id
      WHERE tp.status != 'Pago'
    ''');

    for (final p in parcelasRows) {
      final id = p['id'] as String;
      final venc = p['data_vencimento'] as String;
      final tipo = p['tipo_tributo'] ?? 'Tributo';
      final ano = p['ano_exercicio'] ?? '';
      final numParc = p['numero_parcela'] ?? 1;
      final placa = p['placa'] ?? '';
      final dias = DateHelper.diasRestantes(venc);

      alertas.add(
        AlertaItemModel(
          id: 'parc_$id',
          titulo: '$tipo $ano (Parc. $numParc) — $placa',
          subtitulo: 'Vence em ${DateHelper.isoParaBr(venc)}',
          dataVencimento: venc,
          diasRestantes: dias,
          urgencia: DateHelper.calcularUrgencia(venc),
          categoria: CategoriaAlerta.tributo,
          referenciaId: (p['tributo_id'] as String?) ?? id,
        ),
      );
    }

    // Ordena do mais urgente (menor diasRestantes / vencido) para o menos urgente
    alertas.sort((a, b) => a.diasRestantes.compareTo(b.diasRestantes));

    int vermelho = 0;
    int amarelo = 0;
    int verde = 0;

    for (final item in alertas) {
      if (item.urgencia == NivelUrgencia.vermelho) {
        vermelho++;
      } else if (item.urgencia == NivelUrgencia.amarelo) {
        amarelo++;
      } else {
        verde++;
      }
    }

    return ResumoDashboard(
      criticosVermelho: vermelho,
      atencaoAmarelo: amarelo,
      dentroPrazoVerde: verde,
      totalVeiculos: veiculosRows.length,
      totalMotoristas: motoristasRows.length,
      financeiro: financeiro,
      alertas: alertas,
    );
  }
}
