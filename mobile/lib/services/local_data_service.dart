import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/analytics.dart';
import '../models/ranking.dart';
import '../models/teacher.dart';
import 'data_service.dart';

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c', 'ñ': 'n',
};

String _norm(String s) {
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    b.write(_accents[c] ?? c);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

Map<String, dynamic> _decode(String s) => jsonDecode(s) as Map<String, dynamic>;

/// Dados calculados pelo pipeline Python e embutidos no app (assets/data), sem backend.
/// Regenerar com: python backend/scripts/export_app_data.py
class LocalDataService implements DataService {
  Map<String, dynamic>? _main;
  List<Map<String, dynamic>>? _ranking;
  Map<String, String>? _search; // id -> nome normalizado
  Future<Map<String, dynamic>>? _details; // carregado só ao abrir o primeiro perfil

  Future<Map<String, dynamic>> _data() async {
    if (_main != null) return _main!;
    final raw = await rootBundle.loadString('assets/data/app_data.json');
    _main = await compute(_decode, raw);
    _ranking = List<Map<String, dynamic>>.from(_main!['ranking']);
    _search = {for (final r in _ranking!) '${r['id']}': _norm(r['name'] as String)};
    return _main!;
  }

  Future<Map<String, dynamic>> _detail(int id) async {
    _details ??= rootBundle.loadString('assets/data/teacher_details.json').then((s) => compute(_decode, s));
    final d = (await _details!)['$id'];
    if (d == null) throw const ApiException('Docente não encontrado.', 404);
    return d as Map<String, dynamic>;
  }

  @override
  Future<Fetched<Paged<RankingItem>>> ranking({
    String dimension = 'geral',
    String? search,
    String? department,
    String order = 'desc',
    int page = 1,
    int limit = 20,
    bool cache = false,
  }) async {
    await _data();
    final key = switch (dimension) {
      'ensino' => 'teaching_score',
      'pesquisa' => 'research_score',
      'extensao' => 'extension_score',
      _ => 'final_score',
    };
    // Posição global na dimensão (independe dos filtros), como na API.
    final ranked = _ranking!.where((r) => r[key] != null).toList()
      ..sort((a, b) {
        final c = (b[key] as num).compareTo(a[key] as num);
        return c != 0 ? c : _search!['${a['id']}']!.compareTo(_search!['${b['id']}']!);
      });
    final q = search == null ? '' : _norm(search);
    var rows = <(int, Map<String, dynamic>)>[
      for (var i = 0; i < ranked.length; i++) (i + 1, ranked[i]),
    ].where((e) {
      if (q.isNotEmpty && !_search!['${e.$2['id']}']!.contains(q)) return false;
      if (department != null && (e.$2['department'] as String?)?.toLowerCase() != department.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();
    if (order == 'asc') rows = rows.reversed.toList();
    final total = rows.length;
    final pages = total == 0 ? 1 : (total + limit - 1) ~/ limit;
    final slice = rows.skip((page - 1) * limit).take(limit);
    final items = [
      for (final (pos, r) in slice)
        RankingItem.fromJson({...r, 'position': pos, 'dimension': dimension, 'score': r[key]}),
    ];
    return Fetched(Paged(items, PageMeta(page, limit, total, pages)));
  }

  @override
  Future<Fetched<List<Department>>> departments() async => Fetched([
        for (final d in (await _data())['departments'] as List) Department.fromJson(d),
      ]);

  @override
  Future<Fetched<Overview>> overview() async => Fetched(Overview.fromJson((await _data())['overview']));

  @override
  Future<Fetched<Methodology>> methodology() async =>
      Fetched(Methodology.fromJson((await _data())['methodology']));

  @override
  Future<Fetched<List<SourceInfo>>> sources() async => Fetched([
        for (final s in (await _data())['sources'] as List) SourceInfo.fromJson(s),
      ]);

  @override
  Future<TeacherProfile> teacher(int id) async => TeacherProfile.fromJson((await _detail(id))['profile']);

  @override
  Future<TeacherScores> teacherScores(int id) async => TeacherScores.fromJson((await _detail(id))['scores']);
}
