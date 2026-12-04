import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'providers/providers.dart';
import 'screens/shell.dart';
import 'screens/splash_screen.dart';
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
          create: (_) => AppConfig.useApi ? ApiService() : LocalDataService(),
        ),
        ChangeNotifierProvider(create: (_) => NavProvider()),
        // lazy: false → os dados começam a carregar na abertura, enquanto o splash é exibido.
        ChangeNotifierProvider(
          lazy: false,
          create: (c) => OverviewProvider(c.read<DataService>())..load(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (c) => DashboardProvider(c.read<DataService>())..load(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (c) => RankingProvider(c.read<DataService>())..init(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (c) => MethodologyProvider(c.read<DataService>())..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Ranking Docente UFRN',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Root(),
      ),
    );
  }
}

/// Mostra o splash animado e depois faz um fade para o app.
class _Root extends StatefulWidget {
  const _Root();
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  bool _animDone = false;

  @override
  Widget build(BuildContext context) {
    // Sai do splash quando a animação terminou E os dados iniciais já carregaram (ou falharam).
    final ready =
        !context.watch<DashboardProvider>().loading &&
        !context.watch<OverviewProvider>().loading;
    final splash = !(_animDone && ready);
    // Ícones da barra de status claros sobre o splash azul e escuros no app.
    SystemChrome.setSystemUIOverlayStyle(
      splash ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: splash
          ? SplashScreen(
              key: const ValueKey('splash'),
              onDone: () => setState(() => _animDone = true),
            )
          : const Shell(key: ValueKey('shell')),
    );
  }
}
