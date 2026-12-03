import 'package:flutter/material.dart';

class AdaptiveDestino {
  final String rotulo;
  final IconData icone;
  final IconData iconeSelecionado;
  final Widget tela;

  const AdaptiveDestino({
    required this.rotulo,
    required this.icone,
    required this.iconeSelecionado,
    required this.tela,
  });
}

class AdaptiveScaffold extends StatelessWidget {
  final String titulo;
  final int indiceAtual;
  final ValueChanged<int> onSelecionarIndice;
  final List<AdaptiveDestino> destinos;
  final VoidCallback? onAbrirImportExport;
  final List<Widget>? acoesAppBar;
  final Widget? floatingActionButton;

  const AdaptiveScaffold({
    super.key,
    required this.titulo,
    required this.indiceAtual,
    required this.onSelecionarIndice,
    required this.destinos,
    this.onAbrirImportExport,
    this.acoesAppBar,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.of(context).size.width;
    final isTablet = largura >= 600;

    final List<Widget> acoes = [
      ...?acoesAppBar,
      if (onAbrirImportExport != null)
        IconButton(
          icon: const Icon(Icons.settings),
          tooltip: 'Configurações',
          onPressed: onAbrirImportExport,
        ),
    ];

    if (isTablet) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: acoes,
        ),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: indiceAtual,
              onDestinationSelected: onSelecionarIndice,
              labelType: NavigationRailLabelType.all,
              destinations: destinos
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icone),
                      selectedIcon: Icon(d.iconeSelecionado),
                      label: Text(d.rotulo),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: destinos[indiceAtual].tela),
          ],
        ),
        floatingActionButton: floatingActionButton,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: acoes,
      ),
      body: destinos[indiceAtual].tela,
      bottomNavigationBar: NavigationBar(
        selectedIndex: indiceAtual,
        onDestinationSelected: onSelecionarIndice,
        destinations: destinos
            .map(
              (d) => NavigationDestination(
                icon: Icon(d.icone),
                selectedIcon: Icon(d.iconeSelecionado),
                label: d.rotulo,
              ),
            )
            .toList(),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
