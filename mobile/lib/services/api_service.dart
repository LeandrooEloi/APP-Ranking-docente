import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';
import '../models/analytics.dart';
import '../models/ranking.dart';
import '../models/teacher.dart';
import 'data_service.dart';

/// Único ponto de comunicação HTTP do aplicativo. Cache simples (SharedPreferences):
/// a última resposta bem-sucedida de recursos cacheáveis é usada se a API estiver fora do ar.
class ApiService implements DataService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<Fetched<Map<String, dynamic>>> _get(
    String path, {
    Map<String, String>? query,
    String? cacheKey,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$path').replace(queryParameters: query);
    try {
      final res = await _client.get(uri).timeout(AppConfig.requestTimeout);
      final body = utf8.decode(res.bodyBytes);
      if (res.statusCode != 200) {
        String msg = 'Erro ${res.statusCode} ao consultar a API.';
        try {
          msg = (jsonDecode(body)['error']['message'] as String?) ?? msg;
        } catch (_) {}
        throw ApiException(msg, res.statusCode);
      }
      if (cacheKey != null) _writeCache(cacheKey, body);
      return Fetched(jsonDecode(body) as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    } catch (e) {
      if (cacheKey != null) {
        final cached = await _readCache(cacheKey);
        if (cached != null) {
          return Fetched(jsonDecode(cached) as Map<String, dynamic>, fromCache: true);
        }
      }
      throw ApiException(
        'Não foi possível conectar à API (${AppConfig.baseUrl}). '
        'Verifique se o backend está em execução.',
      );
    }
  }

  Future<void> _writeCache(String key, String body) async {
    try {
      (await SharedPreferences.getInstance()).setString('cache:$key', body);
    } catch (_) {}
  }

  Future<String?> _readCache(String key) async {
    try {
      return (await SharedPreferences.getInstance()).getString('cache:$key');
    } catch (_) {
      return null;
    }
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
    final q = {
      'dimension': dimension,
      'order': order,
      'page': '$page',
      'limit': '$limit',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      'department': ?department,
    };
    final r = await _get('/ranking', query: q, cacheKey: cache ? 'ranking:$dimension:$limit' : null);
    final items = (r.data['data'] as List).map((e) => RankingItem.fromJson(e)).toList();
    return Fetched(Paged(items, PageMeta.fromJson(r.data['meta'])), fromCache: r.fromCache);
  }

  @override
  Future<Fetched<List<Department>>> departments() async {
    final r = await _get('/departments', cacheKey: 'departments');
    return Fetched((r.data['data'] as List).map((e) => Department.fromJson(e)).toList(),
        fromCache: r.fromCache);
  }

  @override
  Future<Fetched<Overview>> overview() async {
    final r = await _get('/analytics/overview', cacheKey: 'overview');
    return Fetched(Overview.fromJson(r.data['data']), fromCache: r.fromCache);
  }

  @override
  Future<Fetched<Methodology>> methodology() async {
    final r = await _get('/methodology', cacheKey: 'methodology');
    return Fetched(Methodology.fromJson(r.data['data']), fromCache: r.fromCache);
  }

  @override
  Future<Fetched<List<SourceInfo>>> sources() async {
    final r = await _get('/sources', cacheKey: 'sources');
    return Fetched((r.data['data'] as List).map((e) => SourceInfo.fromJson(e)).toList(),
        fromCache: r.fromCache);
  }

  @override
  Future<TeacherProfile> teacher(int id) async {
    final r = await _get('/teachers/$id', cacheKey: 'teacher:$id');
    return TeacherProfile.fromJson(r.data['data']);
  }

  @override
  Future<TeacherScores> teacherScores(int id) async {
    final r = await _get('/teachers/$id/scores', cacheKey: 'scores:$id');
    return TeacherScores.fromJson(r.data['data']);
  }
}
