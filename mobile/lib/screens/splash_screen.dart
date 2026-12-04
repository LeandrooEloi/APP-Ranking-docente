import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/logo_mark.dart';

/// Splash animado. Começa no mesmo azul do splash nativo (sem "pulo" na troca) e chama [onDone]
/// quando termina. Os dados já estão sendo carregados pelos providers durante a animação.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));
  Timer? _done;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _done = Timer(const Duration(milliseconds: 2500), widget.onDone);
  }

  @override
  void dispose() {
    _done?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const logoSize = 264.0; // conteúdo ≈148dp, igual ao splash nativo
    return Scaffold(
      backgroundColor: AppColors.blue1,
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // Logo: 0 → 0,75 do tempo. Texto: a partir de 0,55.
          final logoT = Curves.linear.transform((t / 0.75).clamp(0.0, 1.0));
          final textT = Curves.easeOutCubic.transform(((t - 0.55) / 0.45).clamp(0.0, 1.0));
          final glow = Curves.easeOut.transform((t / 0.8).clamp(0.0, 1.0));
          return Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.1),
                radius: 0.9,
                colors: [
                  Color.lerp(AppColors.blue1, AppColors.blue2, 0.45 * glow)!,
                  AppColors.blue1,
                ],
              ),
            ),
            child: Stack(children: [
              Center(
                // O centro visual da marca fica um pouco acima do centro da caixa.
                child: Transform.translate(
                  offset: const Offset(0, logoSize * 0.045),
                  child: LogoMark(size: logoSize, progress: logoT),
                ),
              ),
              Align(
                alignment: const Alignment(0, 0.42),
                child: Opacity(
                  opacity: textT,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - textT)),
                    child: const Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('Ranking Docente',
                          style: TextStyle(
                              color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                      SizedBox(height: 2),
                      Text('UFRN',
                          style: TextStyle(
                              color: Colors.white, fontSize: 26, fontWeight: FontWeight.w300, letterSpacing: 6)),
                      SizedBox(height: 14),
                      Text('Dados abertos · ensino, pesquisa e extensão',
                          style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5, letterSpacing: 0.2)),
                    ]),
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}
