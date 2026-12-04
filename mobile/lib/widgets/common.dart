import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/ranking.dart';

class StarRating extends StatelessWidget {
  const StarRating(this.rating, {super.key, this.size = 16});
  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size, color: i <= rating ? AppColors.star : AppColors.textSecondary.withValues(alpha: 0.5)),
        ],
      );
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(
      child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: AppColors.accent)));
}

class ErrorView extends StatelessWidget {
  const ErrorView(this.message, {super.key, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Tentar novamente')),
          ]),
        ),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
          ]),
        ),
      );
}

class CacheBanner extends StatelessWidget {
  const CacheBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
        child: const Row(children: [
          Icon(Icons.history_rounded, size: 18, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(
              child: Text('API indisponível: exibindo últimos dados salvos no aparelho.',
                  style: TextStyle(fontSize: 12, color: AppColors.warning))),
        ]),
      );
}

class PartialChip extends StatelessWidget {
  const PartialChip({super.key});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Pontuação parcial: nem todas as dimensões têm dados',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(6)),
          child: const Text('parcial', style: TextStyle(fontSize: 10, color: AppColors.warning)),
        ),
      );
}

class DimensionChips extends StatelessWidget {
  const DimensionChips({super.key, required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final d in AppConfig.dimensions)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(dimensionLabels[d]!),
                  selected: selected == d,
                  onSelected: (_) => onSelected(d),
                  labelStyle: TextStyle(
                      color: selected == d ? AppColors.accent : AppColors.textSecondary,
                      fontWeight: selected == d ? FontWeight.w600 : FontWeight.normal),
                ),
              ),
          ],
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          ?trailing,
        ]),
      );
}

/// Linha de docente no ranking.
class RankTile extends StatelessWidget {
  const RankTile({super.key, required this.item, required this.onTap});
  final RankingItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forDimension(item.dimension);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(children: [
            SizedBox(
              width: 42,
              child: Text('${item.position}º',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: item.position <= 3 ? AppColors.accent : AppColors.textSecondary)),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(item.department ?? 'Unidade não informada',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Row(children: [
                  StarRating(
                    item.dimension == 'geral' ? item.rating : starsForScore(item.score),
                    size: 14,
                  ),
                  if (item.dimension != 'geral') ...[
                    const SizedBox(width: 8),
                    Text('Geral ${fmtScore(item.finalScore)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                  if (item.isPartial) ...[const SizedBox(width: 8), const PartialChip()],
                ]),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(fmtScore(item.score), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: color)),
              if (item.dimension != 'geral')
                Text(dimensionLabels[item.dimension]!, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ]),
          ]),
        ),
      ),
    );
  }
}
