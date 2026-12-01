import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/providers.dart';
import 'screens/shell.dart';
import 'core/config.dart';
import 'services/api_service.dart';
import 'services/data_service.dart';
import 'services/local_data_service.dart';

void main() {
  runApp(const RankingApp());
}

class RankingApp extends StatelessWidget {
  const RankingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Padrão: dados embutidos no app (sem backend). Com --dart-define=API_URL=..., usa a API REST.
        Provider<DataService>(
            create: (_) => AppConfig.useApi ? ApiService() : LocalDataService()),
        ChangeNotifierProvider(create: (_) => NavProvider()),
        // Os dados são (re)carregados da API sempre que o aplicativo é aberto.
        ChangeNotifierProvider(create: (c) => OverviewProvider(c.read<DataService>())..load()),
        ChangeNotifierProvider(create: (c) => DashboardProvider(c.read<DataService>())..load()),
        ChangeNotifierProvider(create: (c) => RankingProvider(c.read<DataService>())..init()),
        ChangeNotifierProvider(create: (c) => MethodologyProvider(c.read<DataService>())..load()),
      ],
      child: MaterialApp(
        title: 'Ranking Docente UFRN',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Shell(),
      ),
    );
  }
}
