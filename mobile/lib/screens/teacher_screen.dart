import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/teacher.dart';
import '../services/data_service.dart';
import '../widgets/common.dart';

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key, required this.teacherId});
  final int teacherId;
  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  late Future<(TeacherProfile, TeacherScores)> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final api = context.read<DataService>();
    _future = () async {
      final r = await Future.wait([api.teacher(widget.teacherId), api.teacherScores(widget.teacherId)]);
      return (r[0] as TeacherProfile, r[1] as TeacherScores);
    }();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil do docente')),
      body: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) {
            final msg = snap.error is ApiException ? (snap.error as ApiException).message : '${snap.error}';
            return ErrorView(msg, onRetry: () => setState(_load));
          }
          final (profile, scores) = snap.data!;
          return _Content(profile, scores);
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content(this.p, this.s);
  final TeacherProfile p;
  final TeacherScores s;

  @override
  Widget build(BuildContext context) {
    final sum = p.score;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          InitialsAvatar(p.name, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Text(p.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.2)),
          ),
        ]),
        const SizedBox(height: 14),
        _info(Icons.school_outlined, p.formation == null ? 'Formação não informada' : 'Formação: ${_cap(p.formation!)}'),
        _info(Icons.apartment_rounded, p.department ?? 'Unidade não informada'),
        if (p.category != null) _info(Icons.badge_outlined, '${_cap(p.category!)}${p.workload != null ? ' · ${p.workload}' : ''}'),
        const SizedBox(height: 16),
        if (sum == null)
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Este docente não possui dados suficientes para ser classificado.')))
        else ...[
          _Summary(sum),
          if (sum.peerComparison != null) _PeerComparisonCard(sum),
          if (sum.isPartial) _PartialNotice(s),
          const SectionTitle('Notas por dimensão'),
          _DimensionChart(s),
          const SizedBox(height: 8),
          for (final d in s.dimensions) _DimensionCard(d, sum.peerComparison),
        ],
        const SectionTitle('Indicadores utilizados no cálculo'),
        _TeachingSection(s),
        _ResearchSection(s),
        _ExtensionSection(s),
      ],
    );
  }

  static String _cap(String v) => v.isEmpty ? v : v[0].toUpperCase() + v.substring(1).toLowerCase();

  Widget _info(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          Icon(i, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(color: AppColors.textSecondary))),
        ]),
      );
}

class _Summary extends StatelessWidget {
  const _Summary(this.s);
  final ScoreSummary s;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Posição no ranking', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text('${s.rankingPosition}º',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.blue1)),
                Text('de ${fmtInt(s.totalRanked)} docentes',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Nota final', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text(fmtScore(s.finalScore), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
              StarRating(s.rating, size: 20),
            ]),
          ]),
        ),
      );
}

class _PeerComparisonCard extends StatelessWidget {
  const _PeerComparisonCard(this.s);
  final ScoreSummary s;

  static String _diffText(double diff) {
    final sign = diff >= 0 ? '+' : '';
    return '$sign${fmtScore(diff)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = s.peerComparison!;
    final diffDept = p.departmentAvgFinal == null ? null : s.finalScore - p.departmentAvgFinal!;
    final diffUfrn = p.ufrnAvgFinal == null ? null : s.finalScore - p.ufrnAvgFinal!;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Card(
        color: AppColors.surfaceHigh,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.compare_arrows_rounded, size: 18, color: AppColors.accent),
              SizedBox(width: 8),
              Text('Comparação frente aos pares', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Posição na unidade', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  Text(
                    p.departmentPosition != null ? '${p.departmentPosition}º de ${fmtInt(p.departmentTotal)}' : 'N/D',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ensino),
                  ),
                  if (diffDept != null)
                    Text(
                      '${_diffText(diffDept)} vs média local (${fmtScore(p.departmentAvgFinal)})',
                      style: TextStyle(fontSize: 11, color: diffDept >= 0 ? AppColors.pesquisa : AppColors.textSecondary),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('Faixa na UFRN', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  Text(
                    'Top ${fmtScore(p.percentileTop, 1)}%',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.accent),
                  ),
                  if (diffUfrn != null)
                    Text(
                      '${_diffText(diffUfrn)} vs média UFRN (${fmtScore(p.ufrnAvgFinal)})',
                      style: TextStyle(fontSize: 11, color: diffUfrn >= 0 ? AppColors.pesquisa : AppColors.textSecondary),
                    ),
                ]),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _PartialNotice extends StatelessWidget {
  const _PartialNotice(this.s);
  final TeacherScores s;

  @override
  Widget build(BuildContext context) {
    final used = s.dimensions.where((d) => d.available).toList();
    final missing = s.dimensions.where((d) => !d.available).map((d) => d.label).join(', ');
    final weights = used.map((d) => '${d.label} ${((d.effectiveWeight ?? 0) * 100).round()}%').join(' · ');
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.warning),
          SizedBox(width: 8),
          Text('Pontuação parcial', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.warning)),
        ]),
        const SizedBox(height: 6),
        Text('Sem dados de: $missing. Os pesos das dimensões disponíveis foram renormalizados ($weights); nenhuma nota zero foi atribuída.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ]),
    );
  }
}

class _DimensionChart extends StatelessWidget {
  const _DimensionChart(this.s);
  final TeacherScores s;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
        child: SizedBox(
          height: 200,
          child: BarChart(BarChartData(
            maxY: 10,
            minY: 0,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: 2,
                getDrawingHorizontalLine: (_) => FlLine(color: AppColors.surfaceHigh, strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            barTouchData: BarTouchData(enabled: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                      showTitles: true,
                      interval: 2,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)))),
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (v, _) {
                        final d = s.dimensions[v.toInt()];
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(d.label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            Text(d.available ? fmtScore(d.score) : 'sem dados',
                                style: TextStyle(
                                    fontSize: d.available ? 13 : 10,
                                    fontWeight: FontWeight.w700,
                                    color: d.available ? AppColors.forDimension(d.key) : AppColors.textSecondary)),
                          ]),
                        );
                      })),
            ),
            barGroups: [
              for (var i = 0; i < s.dimensions.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: s.dimensions[i].score ?? 0,
                    width: 36,
                    color: AppColors.forDimension(s.dimensions[i].key),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    backDrawRodData: BackgroundBarChartRodData(show: true, toY: 10, color: AppColors.surfaceHigh),
                  ),
                ]),
            ],
          )),
        ),
      ),
    );
  }
}

class _DimensionCard extends StatelessWidget {
  const _DimensionCard(this.d, [this.peer]);
  final DimensionDetail d;
  final PeerComparison? peer;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forDimension(d.key);
    final deptAvg = peer?.deptAvgFor(d.key);
    final ufrnAvg = peer?.ufrnAvgFor(d.key);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(width: 6, height: 48, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${d.label} (peso ${(d.weight * 100).round()}%)', style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  d.available
                      ? '${d.position}º de ${fmtInt(d.totalRanked)} nesta dimensão'
                          '${d.effectiveWeight != null && (d.effectiveWeight! - d.weight).abs() > 0.001 ? ' · peso efetivo ${((d.effectiveWeight!) * 100).round()}%' : ''}'
                      : d.reasonUnavailable ?? 'Dimensão indisponível',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                if (d.available && (deptAvg != null || ufrnAvg != null))
                  Text(
                    '${deptAvg != null ? 'Média unidade: ${fmtScore(deptAvg)} · ' : ''}Média UFRN: ${fmtScore(ufrnAvg)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
              ]),
            ),
            Text(d.available ? fmtScore(d.score) : 'N/D',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: d.available ? color : AppColors.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.color, required this.children});
  final String title;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              ...children,
            ]),
          ),
        ),
      );
}

Widget _kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(child: Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ]),
    );

Widget _row(List<String> cells, {bool header = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(
            flex: i == 0 ? 3 : 2,
            child: Text(cells[i],
                textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                style: header
                    ? const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)
                    : const TextStyle(fontSize: 13)),
          ),
      ]),
    );

Widget _unavailable(String text) =>
    Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13));

class _TeachingSection extends StatelessWidget {
  const _TeachingSection(this.s);
  final TeacherScores s;

  @override
  Widget build(BuildContext context) {
    if (s.history.isEmpty) {
      return _Block(title: 'Ensino', color: AppColors.ensino,
          children: [_unavailable('Sem avaliações de docência vinculadas a este docente.')]);
    }
    final hist = s.history.reversed.toList(); // cronológico
    final recent = s.history.take(8).toList();
    final step = (hist.length / 4).ceil().clamp(1, 100);
    final allVals = [for (final e in hist) ...[?e.posture, ?e.performance]];
    final minY = allVals.isEmpty ? 0.0 : ((allVals.reduce((a, b) => a < b ? a : b) - 0.5).floorToDouble()).clamp(0.0, 8.0);
    List<FlSpot> spots(double? Function(TeachingItem) f) =>
        [for (var i = 0; i < hist.length; i++) if (f(hist[i]) != null) FlSpot(i.toDouble(), f(hist[i])!)];
    return _Block(title: 'Ensino — avaliações dos discentes', color: AppColors.ensino, children: [
      _kv('Média ponderada (recência e nº de discentes)', fmtScore(s.teachingAverage)),
      _kv('Semestres avaliados', '${s.history.length}'),
      _kv('Discentes avaliadores (total)', fmtInt(s.totalStudents)),
      const SizedBox(height: 12),
      if (hist.length > 1)
        SizedBox(
          height: 160,
          child: LineChart(LineChartData(
            minY: minY,
            maxY: 10,
            gridData: FlGridData(drawVerticalLine: false, horizontalInterval: 1,
                getDrawingHorizontalLine: (_) => FlLine(color: AppColors.surfaceHigh, strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            lineTouchData: const LineTouchData(enabled: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, interval: 1, reservedSize: 24,
                  getTitlesWidget: (v, _) => Text(v.toInt().toString(), style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)))),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, interval: 1,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= hist.length || i % step != 0) return const SizedBox();
                    if (i != hist.length - 1 && hist.length - 1 - i < step * 0.6) return const SizedBox();
                    return Text('${hist[i].year}.${hist[i].period}', style: const TextStyle(fontSize: 9, color: AppColors.textSecondary));
                  })),
            ),
            lineBarsData: [
              LineChartBarData(spots: spots((e) => e.posture), color: AppColors.ensino, barWidth: 2, dotData: const FlDotData(show: false), isCurved: true),
              LineChartBarData(spots: spots((e) => e.performance), color: AppColors.accent, barWidth: 2, dotData: const FlDotData(show: false), isCurved: true),
            ],
          )),
        ),
      const SizedBox(height: 6),
      const Row(children: [
        Icon(Icons.circle, size: 8, color: AppColors.ensino), SizedBox(width: 4),
        Text('Postura profissional', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        SizedBox(width: 12),
        Icon(Icons.circle, size: 8, color: AppColors.accent), SizedBox(width: 4),
        Text('Atuação profissional', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ]),
      const SizedBox(height: 12),
      const Text('Histórico recente', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
      const SizedBox(height: 4),
      _row(['Semestre', 'Turmas', 'Discentes', 'Postura', 'Atuação'], header: true),
      for (final e in recent)
        _row(['${e.year}.${e.period}', '${e.classesCount}', '${e.studentsCount}', fmtScore(e.posture, 1), fmtScore(e.performance, 1)]),
    ]);
  }
}

class _ResearchSection extends StatelessWidget {
  const _ResearchSection(this.s);
  final TeacherScores s;

  @override
  Widget build(BuildContext context) {
    final dim = s.dimensions.firstWhere((d) => d.key == 'pesquisa');
    if (!dim.available) {
      return _Block(title: 'Pesquisa', color: AppColors.pesquisa,
          children: [_unavailable(dim.reasonUnavailable ?? 'Sem dados de pesquisa.')]);
    }
    final years = s.researchByYear.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return _Block(title: 'Pesquisa — produção acadêmica (Lattes, 2011-2020)', color: AppColors.pesquisa, children: [
      _kv('Pontos totais ponderados', fmtScore(s.researchPoints, 1)),
      if (s.researchByType.isEmpty)
        _unavailable('Nenhuma produção registrada no período; a nota reflete a posição entre os docentes.')
      else ...[
        const SizedBox(height: 8),
        for (final t in s.researchByType.take(8))
          _kv('${t.label}: ${t.quantity} × ${fmtScore(t.weight, 1)}', '${fmtScore(t.points, 1)} pts'),
        if (s.researchByType.length > 8)
          Text('+ ${s.researchByType.length - 8} outros indicadores', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        if (years.length > 1) ...[
          const SizedBox(height: 12),
          const Text('Pontos por ano', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          SizedBox(
            height: 110,
            child: BarChart(BarChartData(
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              barTouchData: BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(), rightTitles: const AxisTitles(), leftTitles: const AxisTitles(),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= years.length) return const SizedBox();
                      return Text('${years[i].key % 100}'.padLeft(2, '0'), style: const TextStyle(fontSize: 9, color: AppColors.textSecondary));
                    })),
              ),
              barGroups: [
                for (var i = 0; i < years.length; i++)
                  BarChartGroupData(x: i, barRods: [BarChartRodData(toY: years[i].value, width: 12, color: AppColors.pesquisa,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)))]),
              ],
            )),
          ),
        ],
      ],
    ]);
  }
}

class _ExtensionSection extends StatelessWidget {
  const _ExtensionSection(this.s);
  final TeacherScores s;

  @override
  Widget build(BuildContext context) {
    final dim = s.dimensions.firstWhere((d) => d.key == 'extensao');
    if (!dim.available) {
      return _Block(title: 'Extensão', color: AppColors.extensao,
          children: [_unavailable(dim.reasonUnavailable ?? 'Sem dados de extensão.')]);
    }
    final recent = s.extensionByYear.reversed.take(8).toList();
    return _Block(title: 'Extensão — atividades coordenadas', color: AppColors.extensao, children: [
      _kv('Atividades coordenadas', '${s.totalActivities}'),
      _kv('Produtos gerados', '${s.totalProducts}'),
      _kv('Pontos (com decaimento temporal)', fmtScore(s.extensionPoints, 1)),
      const SizedBox(height: 8),
      for (final e in recent) _kv('${e.year}', '${e.activityCount} atividade(s) · ${e.productCount} produto(s)'),
    ]);
  }
}
