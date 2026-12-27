import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/analysis_provider.dart';
import '../widgets/loading_overlay.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

/// Navigation principale : barre du bas, accessible au pouce.
class RootShell extends StatelessWidget {
  const RootShell({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    return PopScope(
      // le bouton retour ramene d'abord a l'accueil
      canPop: p.tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) p.goTo(0);
      },
      child: LoadingOverlay(
        loading: p.loading,
        label: p.loadingLabel,
        child: Scaffold(
          body: IndexedStack(
            index: p.tab,
            children: const [
              DashboardScreen(),
              HomeScreen(),
              HistoryScreen(),
              SettingsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: p.tab,
            onDestinationSelected: p.goTo,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Accueil',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome),
                label: 'Analyser',
              ),
              NavigationDestination(
                icon: Icon(Icons.schedule),
                label: 'Historique',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
