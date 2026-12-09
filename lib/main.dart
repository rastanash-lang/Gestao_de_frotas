import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/configuracao_repository.dart';
import 'presentation/screens/config/import_export_screen.dart';
import 'presentation/screens/dashboard/dashboard_screen.dart';
import 'presentation/screens/financeiro/financeiro_screen.dart';
import 'presentation/screens/motoristas/motoristas_screen.dart';
import 'presentation/screens/veiculos/veiculos_screen.dart';
import 'presentation/widgets/adaptive_scaffold.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);
  await DatabaseHelper.instance.database;
  await ConfiguracaoRepository(() => DatabaseHelper.instance.database).carregar();
  await NotificationService.instance.inicializar();

  runApp(const GestaoFrotasApp());
}

class GestaoFrotasApp extends StatelessWidget {
  const GestaoFrotasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestão de Frotas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [
        Locale('pt', 'BR'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomePrincipalScreen(),
    );
  }
}

class HomePrincipalScreen extends StatefulWidget {
  const HomePrincipalScreen({super.key});

  @override
  State<HomePrincipalScreen> createState() => _HomePrincipalScreenState();
}

class _HomePrincipalScreenState extends State<HomePrincipalScreen> {
  int _indiceAtual = 0;
  int _versaoRecarga = 0;

  void _forcarRecarga() {
    setState(() => _versaoRecarga++);
  }

  @override
  Widget build(BuildContext context) {
    final destinos = [
      AdaptiveDestino(
        rotulo: 'Dashboard',
        icone: Icons.dashboard_outlined,
        iconeSelecionado: Icons.dashboard,
        tela: DashboardScreen(
          key: ValueKey('dash_$_versaoRecarga'),
          onAtualizarTudo: _forcarRecarga,
        ),
      ),
      AdaptiveDestino(
        rotulo: 'Veículos',
        icone: Icons.local_shipping_outlined,
        iconeSelecionado: Icons.local_shipping,
        tela: VeiculosScreen(key: ValueKey('veic_$_versaoRecarga')),
      ),
      AdaptiveDestino(
        rotulo: 'Motoristas',
        icone: Icons.badge_outlined,
        iconeSelecionado: Icons.badge,
        tela: MotoristasScreen(key: ValueKey('mot_$_versaoRecarga')),
      ),
      AdaptiveDestino(
        rotulo: 'Financeiro',
        icone: Icons.payments_outlined,
        iconeSelecionado: Icons.payments,
        tela: FinanceiroScreen(key: ValueKey('fin_$_versaoRecarga')),
      ),
    ];

    return AdaptiveScaffold(
      titulo: 'Gestão de Frotas',
      indiceAtual: _indiceAtual,
      onSelecionarIndice: (idx) {
        setState(() {
          _indiceAtual = idx;
          _versaoRecarga++;
        });
      },
      destinos: destinos,
      onAbrirImportExport: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ImportExportScreen()),
        );
        _forcarRecarga();
      },
    );
  }
}
