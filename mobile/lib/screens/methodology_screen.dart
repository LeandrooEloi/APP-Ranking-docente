import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../providers/providers.dart';
import '../widgets/common.dart';

class MethodologyScreen extends StatelessWidget {
  const MethodologyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MethodologyProvider>();
    final m = p.methodology;
    if (m == null) {
      if (p.error != null) return ErrorView(p.error!, onRetry: p.load);
      return const LoadingView();
    }
    final tt = Theme.of(context).textTheme;
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: p.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text('Metodologia', style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          if (p.fromCache) ...[const SizedBox(height: 8), const CacheBanner()],
          const SectionTitle('Objetivo'),
          Text(m.objective, style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
          const SectionTitle('Fórmula'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.formula, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
                const SizedBox(height: 8),
                Text(m.partialRule, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
              ]),
            ),
          ),
          const SectionTitle('Dimensões e pesos'),
          for (final d in m.dimensions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.forDimension(d['key']), shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(d['label'], style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text('${((d['weight'] as num) * 100).round()}%',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.forDimension(d['key']))),
                    ]),
                    const SizedBox(height: 6),
                    Text(d['description'], style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
                    const SizedBox(height: 6),
                    Text('Fonte: ${d['source']}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textSecondary)),
                  ]),
                ),
              ),
            ),
          const SectionTitle('Classificação por estrelas'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                for (final s in m.stars)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      StarRating(s['stars'], size: 18),
                      const Spacer(),
                      Text('nota ≥ ${fmtScore((s['min'] as num).toDouble(), 1)}'),
                    ]),
                  ),
              ]),
            ),
          ),
          const SectionTitle('Indicadores de pesquisa (pontos por unidade)'),
          for (final g in m.researchIndicators)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ExpansionTile(
                  title: Text(g['group'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    for (final i in g['items'])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(children: [
                          Expanded(child: Text(i['label'], style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                          Text(fmtScore((i['points'] as num).toDouble(), 1), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ]),
                      ),
                  ],
                ),
              ),
            ),
          const SectionTitle('Fontes oficiais'),
          for (final s in p.sources)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    SelectableText(s.sourceUrl, style: const TextStyle(fontSize: 12, color: AppColors.accent)),
                    const SizedBox(height: 6),
                    Text('Publicada no portal em: ${fmtIsoDate(s.datasetUpdatedAt)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text('Importada em: ${fmtDate(s.lastImportedAt)} · ${fmtInt(s.recordsImported)} registros usados, ${fmtInt(s.recordsRejected)} descartados',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text('Última atualização do cálculo: ${fmtDate(m.lastCalculatedAt)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SectionTitle('Limitações metodológicas'),
          for (final l in m.limitations)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning)),
                const SizedBox(width: 8),
                Expanded(child: Text(l, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4))),
              ]),
            ),
        ],
      ),
    );
  }
}
