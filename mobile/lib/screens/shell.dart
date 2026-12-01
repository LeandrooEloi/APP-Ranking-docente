import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/providers.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'methodology_screen.dart';
import 'ranking_screen.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  static const _pages = [DashboardScreen(), RankingScreen(), AnalyticsScreen(), MethodologyScreen()];

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: nav.index, children: _pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: nav.index,
        onDestinationSelected: nav.go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.format_list_numbered_rounded), selectedIcon: Icon(Icons.format_list_numbered_rounded), label: 'Ranking'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'Análises'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'Metodologia'),
        ],
      ),
    );
  }
}
