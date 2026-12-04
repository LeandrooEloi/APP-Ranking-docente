import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Marca do app: três barras ascendentes com um círculo dourado. Mesma geometria de tool/make_brand_assets.py.
/// [progress] (0..1) anima a entrada: barras sobem em sequência e o círculo surge por último.
class LogoMark extends StatelessWidget {
  const LogoMark({
    super.key,
    this.size = 96,
    this.progress = 1,
    this.barColor = Colors.white,
    this.starColor = const Color(0xFFFFC83D),
  });

  final double size;
  final double progress;
  final Color barColor, starColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _LogoPainter(progress, barColor, starColor)),
  );
}

/// Ícone quadrado com o degradê Azul 01 → Azul 02 e a marca (usado no cabeçalho, p.ex.).
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.26),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.blue1, AppColors.blue2],
      ),
    ),
    child: LogoMark(size: size),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.t, this.barColor, this.starColor);
  final double t;
  final Color barColor, starColor;

  // (x, altura) de cada barra, na unidade [0,1].
  static const _bars = [(0.20, 0.18), (0.42, 0.32), (0.64, 0.46)];
  static const _barW = 0.16, _baseline = 0.78, _radius = 0.04;
  static const _dotC = Offset(0.72, 0.215);
  static const _dotR = 0.08;

  double _seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()..isAntiAlias = true;

    // Barras: cada uma cresce a partir da base, com pequeno atraso entre elas.
    const order = [0.0, 0.12, 0.24];
    for (var i = 0; i < _bars.length; i++) {
      final k = Curves.easeOutBack.transform(_seg(order[i], order[i] + 0.5));
      final (x, h) = _bars[i];
      final height = h * k;
      if (height <= 0) continue;
      final r = Rect.fromLTRB(
        x * s,
        (_baseline - height) * s,
        (x + _barW) * s,
        _baseline * s,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(_radius * s)),
        paint..color = barColor,
      );
    }

    // Círculo: surge no fim, com efeito elástico, e "pousa" sobre a barra mais alta.
    final st = Curves.elasticOut.transform(_seg(0.55, 1.0));
    if (st > 0) {
      final rise = (1 - st.clamp(0.0, 1.0)) * 0.06;
      canvas.drawCircle(
        Offset(_dotC.dx * s, (_dotC.dy - rise) * s),
        _dotR * s * st.clamp(0.0, 1.3),
        paint..color = starColor,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.t != t || old.barColor != barColor || old.starColor != starColor;
}
