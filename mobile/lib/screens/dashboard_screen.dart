import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/ranking.dart';
import '../providers/providers.dart';
import '../widgets/common.dart';
import 'teacher_screen.dart';

void openTeacher(BuildContext context, int id) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TeacherScreen(teacherId: id)));

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();
    final ov = context.watch<OverviewProvider>();

    Future<void> refresh() async {
      await Future.wait([dash.load(), ov.load()]);
    }

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Ranking Docente UFRN',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
              'Classificação de docentes a partir de dados abertos da UFRN: ensino (40%), pesquisa (40%) e extensão (20%).',
              style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if (dash.fromCache || ov.fromCache) const CacheBanner(),
          _Stats(ov),
          const SizedBox(height: 16),
          DimensionChips(selected: dash.dimension, onSelected: dash.setDimension),
          const SizedBox(height: 12),
          if (dash.loading && dash.top.isEmpty)
            const SizedBox(height: 240, child: LoadingView())
          else if (dash.error != null)
            SizedBox(height: 280, child: ErrorView(dash.error!, onRetry: refresh))
          else if (dash.top.isEmpty)
            const SizedBox(height: 200, child: EmptyView('Nenhum docente classificado nesta dimensão.'))
          else ...[
            _Podium(items: dash.top.take(3).toList()),
            SectionTitle('Melhores classificados — ${dimensionLabels[dash.dimension]}'),
            for (final it in dash.top.skip(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RankTile(item: it, onTap: () => openTeacher(context, it.id)),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                context.read<RankingProvider>().setDimension(dash.dimension);
                context.read<NavProvider>().go(1);
              },
              icon: const Icon(Icons.format_list_numbered_rounded),
              label: const Text('Ver ranking completo'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.ov);
  final OverviewProvider ov;

  @override
  Widget build(BuildContext context) {
    final o = ov.overview;
    return Row(children: [
      Expanded(child: _StatCard(icon: Icons.groups_rounded, label: 'Docentes avaliados',
          value: o == null ? '…' : fmtInt(o.evaluatedTeachers),
          hint: o == null ? null : 'de ${fmtInt(o.totalTeachers)} docentes')),
      const SizedBox(width: 12),
      Expanded(child: _StatCard(icon: Icons.bar_chart_rounded, label: 'Média geral',
          value: o == null ? '…' : fmtScore(o.averageScore), hint: 'nota final (0-10)')),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, this.hint});
  final IconData icon;
  final String label, value;
  final String? hint;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: AppColors.accent),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            if (hint != null) Text(hint!, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ),
      );
}

class _Podium extends StatelessWidget {
  const _Podium({required this.items});
  final List<RankingItem> items;

  @override
  Widget build(BuildContext context) {
    // Ordem visual: 2º, 1º, 3º
    final order = [if (items.length > 1) 1, 0, if (items.length > 2) 2];
    const heights = {0: 120.0, 1: 96.0, 2: 80.0};
    const medals = {0: Color(0xFFFFD54F), 1: Color(0xFFCFD8DC), 2: Color(0xFFD7A06B)};
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: GestureDetector(
              onTap: () => openTeacher(context, items[i].id),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(children: [
                  Icon(Icons.emoji_events_rounded, color: medals[i], size: i == 0 ? 36 : 28),
                  const SizedBox(height: 4),
                  Text(items[i].name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(items[i].department ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Container(
                    height: heights[i],
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                      border: Border(top: BorderSide(color: medals[i]!, width: 3)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${items[i].position}º',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: medals[i])),
                      Text(fmtScore(items[i].score),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      StarRating(
                        items[i].dimension == 'geral' ? items[i].rating : starsForScore(items[i].score),
                        size: 12,
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
      ],
    );
  }
}
