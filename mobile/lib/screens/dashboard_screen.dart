import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/ranking.dart';
import '../providers/providers.dart';
import '../widgets/common.dart';
import '../widgets/logo_mark.dart';
import 'teacher_screen.dart';

void openTeacher(BuildContext context, int id) =>
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => TeacherScreen(teacherId: id)));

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
          _Hero(ov),
          const SizedBox(height: 16),
          if (dash.fromCache || ov.fromCache) const CacheBanner(),
          DimensionChips(
            selected: dash.dimension,
            onSelected: dash.setDimension,
          ),
          const SizedBox(height: 12),
          if (dash.loading && dash.top.isEmpty)
            const SizedBox(height: 240, child: LoadingView())
          else if (dash.error != null)
            SizedBox(
              height: 280,
              child: ErrorView(dash.error!, onRetry: refresh),
            )
          else if (dash.top.isEmpty)
            const SizedBox(
              height: 200,
              child: EmptyView('Nenhum docente classificado nesta dimensão.'),
            )
          else ...[
            _Podium(items: dash.top.take(3).toList()),
            SectionTitle(
              'Melhores classificados — ${dimensionLabels[dash.dimension]}',
            ),
            for (final it in dash.top.skip(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RankTile(
                  item: it,
                  onTap: () => openTeacher(context, it.id),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                context.read<RankingProvider>().setDimension(dash.dimension);
                context.read<NavProvider>().go(1);
              },
              child: const Text('Ver ranking completo'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero(this.ov);
  final OverviewProvider ov;

  @override
  Widget build(BuildContext context) {
    final o = ov.overview;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.blue1, Color(0xFF0B6FB8)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              LogoTile(size: 38),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ranking Docente UFRN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Classificação de docentes a partir de dados abertos: ensino 40%, pesquisa 40% e extensão 20%.',
            style: TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  value: o == null ? '…' : fmtInt(o.evaluatedTeachers),
                  label: 'docentes avaliados',
                ),
              ),
              Container(width: 1, height: 34, color: const Color(0x33FFFFFF)),
              const SizedBox(width: 18),
              Expanded(
                child: _HeroStat(
                  value: o == null ? '…' : fmtScore(o.averageScore),
                  label: 'média geral (0-10)',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});
  final String value, label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(
        label,
        style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
      ),
    ],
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: GestureDetector(
              onTap: () => openTeacher(context, items[i].id),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: [
                    InitialsAvatar(items[i].name, size: i == 0 ? 52 : 44),
                    const SizedBox(height: 8),
                    Text(
                      items[i].name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].department ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: heights[i],
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(
                              AppColors.blue1,
                              AppColors.blue2,
                              i == 0 ? 0.0 : (i == 1 ? 0.35 : 0.6),
                            )!,
                            AppColors.blue1,
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${items[i].position}º',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            fmtScore(items[i].score),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StarRating(
                            items[i].dimension == 'geral'
                                ? items[i].rating
                                : starsForScore(items[i].score),
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
