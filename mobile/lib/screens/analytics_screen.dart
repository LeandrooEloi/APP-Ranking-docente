import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/analytics.dart';
import '../providers/providers.dart';
import '../widgets/common.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OverviewProvider>();
    final o = p.overview;
    if (o == null) {
      if (p.error != null) return ErrorView(p.error!, onRetry: p.load);
      return const LoadingView();
    }
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: p.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Análises', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
              '${fmtInt(o.evaluatedTeachers)} docentes classificados · ${fmtInt(o.partialTeachers)} com pontuação parcial'
              '${o.lastCalculatedAt != null ? ' · calculado em ${fmtDate(o.lastCalculatedAt)}' : ''}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 12),
          if (p.fromCache) const CacheBanner(),
          _ChartCard(
            title: 'Distribuição das pontuações finais',
            subtitle: 'Quantidade de docentes por faixa de nota (0-10)',
            child: _Bars(
              labels: [for (final b in o.scoreDistribution) b.label],
              values: [for (final b in o.scoreDistribution) b.count.toDouble()],
              colors: [AppColors.accent],
            ),
          ),
          _ChartCard(
            title: 'Docentes por classificação',
            subtitle: 'Estrelas: 5 ≥ 9,0 · 4 ≥ 8,0 · 3 ≥ 7,0 · 2 ≥ 5,0 · 1 < 5,0',
            child: _Bars(
              labels: [for (var i = 1; i <= 5; i++) '$i ★'],
              values: [for (var i = 1; i <= 5; i++) (o.starDistribution['$i'] ?? 0).toDouble()],
              colors: [AppColors.star],
            ),
          ),
          _ChartCard(
            title: 'Comparação entre Ensino, Pesquisa e Extensão',
            subtitle: 'Docentes com nota em cada dimensão. As notas são percentis (média ≈ 5 por construção); '
                'a diferença está na cobertura dos dados.',
            child: _Bars(
              labels: const ['Ensino', 'Pesquisa', 'Extensão'],
              values: [for (final d in ['ensino', 'pesquisa', 'extensao']) (o.dimensionCoverage[d] ?? 0).toDouble()],
              colors: const [AppColors.ensino, AppColors.pesquisa, AppColors.extensao],
            ),
          ),
          _DepartmentCard(o),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.subtitle, required this.child});
  final String title, subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              child,
            ]),
          ),
        ),
      );
}

/// Gráfico de barras simples com valor sobre cada barra. [colors] com 1 cor = cor única; senão uma por barra.
class _Bars extends StatelessWidget {
  const _Bars({required this.labels, required this.values, required this.colors});
  final List<String> labels;
  final List<double> values;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: 190,
      child: BarChart(BarChartData(
        maxY: maxV == 0 ? 1 : maxV * 1.18,
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (g, _, r, _) => BarTooltipItem(
                '${labels[g.x]}\n${fmtInt(r.toY.round())}', const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(labels[v.toInt()], style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                          Text(fmtInt(values[v.toInt()].round()),
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                        ]),
                      ))),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: values[i],
                width: values.length > 6 ? 18 : 34,
                color: colors.length == 1 ? colors.first : colors[i],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
              ),
            ]),
        ],
      )),
    );
  }
}

class _DepartmentCard extends StatefulWidget {
  const _DepartmentCard(this.o);
  final Overview o;
  @override
  State<_DepartmentCard> createState() => _DepartmentCardState();
}

class _DepartmentCardState extends State<_DepartmentCard> {
  bool top = true;
  static const minTeachers = 5;

  @override
  Widget build(BuildContext context) {
    final list = widget.o.departments.where((d) => d.evaluated >= minTeachers && d.averageScore != null).toList()
      ..sort((a, b) => top ? b.averageScore!.compareTo(a.averageScore!) : a.averageScore!.compareTo(b.averageScore!));
    final shown = list.take(10).toList();
    return _ChartCard(
      title: 'Média da nota final por unidade',
      subtitle: 'Unidades com ao menos $minTeachers docentes classificados (${list.length} unidades)',
      child: Column(children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Maiores médias')),
            ButtonSegment(value: false, label: Text('Menores médias')),
          ],
          selected: {top},
          onSelectionChanged: (s) => setState(() => top = s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 12),
        for (final d in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(d.department, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                Text('${fmtScore(d.averageScore)}  (${d.evaluated})',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (d.averageScore! / 10).clamp(0, 1),
                  minHeight: 8,
                  color: AppColors.accent,
                  backgroundColor: AppColors.surfaceHigh,
                ),
              ),
            ]),
          ),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Entre parênteses: docentes classificados na unidade.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ),
      ]),
    );
  }
}
