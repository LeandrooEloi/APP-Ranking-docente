import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../providers/providers.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart' show openTeacher;

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});
  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final _scroll = ScrollController();
  final _searchCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        context.read<RankingProvider>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchCtl.dispose();
    super.dispose();
  }

  Future<void> _pickDepartment(RankingProvider p) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _DepartmentSheet(p),
    );
    if (chosen == null) return;
    p.setDepartment(chosen == '__all__' ? null : chosen);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RankingProvider>();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ranking', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtl,
            onChanged: p.setSearch,
            decoration: InputDecoration(
              hintText: 'Buscar docente por nome',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchCtl.clear();
                        p.setSearch('');
                        setState(() {});
                      }),
            ),
          ),
          const SizedBox(height: 10),
          DimensionChips(selected: p.dimension, onSelected: p.setDimension),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickDepartment(p),
                icon: const Icon(Icons.apartment_rounded, size: 18),
                label: Text(p.department ?? 'Todas as unidades', maxLines: 1, overflow: TextOverflow.ellipsis),
                style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: p.department == null ? AppColors.textSecondary : AppColors.accent),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: p.order == 'desc' ? 'Maiores notas primeiro' : 'Menores notas primeiro',
              onPressed: p.toggleOrder,
              icon: Icon(p.order == 'desc' ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded),
            ),
          ]),
          const SizedBox(height: 6),
          if (!p.loading && p.error == null)
            Text('${fmtInt(p.total)} docentes', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      ),
      Expanded(child: _body(p)),
    ]);
  }

  Widget _body(RankingProvider p) {
    if (p.loading && p.items.isEmpty) return const LoadingView();
    if (p.error != null) return ErrorView(p.error!, onRetry: p.reload);
    if (p.items.isEmpty) return const EmptyView('Nenhum docente encontrado com esses filtros.');
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: p.reload,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: p.items.length + (p.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          if (i >= p.items.length) {
            return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
          }
          final it = p.items[i];
          return RankTile(item: it, onTap: () => openTeacher(context, it.id));
        },
      ),
    );
  }
}

class _DepartmentSheet extends StatefulWidget {
  const _DepartmentSheet(this.p);
  final RankingProvider p;
  @override
  State<_DepartmentSheet> createState() => _DepartmentSheetState();
}

class _DepartmentSheetState extends State<_DepartmentSheet> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final deps = widget.p.departments
        .where((d) => d.name.toLowerCase().contains(q.toLowerCase()))
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => q = v),
                decoration: const InputDecoration(hintText: 'Filtrar unidade', prefixIcon: Icon(Icons.search)),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.all_inclusive),
              title: const Text('Todas as unidades'),
              onTap: () => Navigator.pop(context, '__all__'),
            ),
            Expanded(
              child: deps.isEmpty
                  ? const EmptyView('Nenhuma unidade encontrada.')
                  : ListView.builder(
                      itemCount: deps.length,
                      itemBuilder: (_, i) => ListTile(
                        title: Text(deps[i].name),
                        trailing: Text('${deps[i].teachers}', style: const TextStyle(color: AppColors.textSecondary)),
                        selected: deps[i].name == widget.p.department,
                        onTap: () => Navigator.pop(context, deps[i].name),
                      ),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
