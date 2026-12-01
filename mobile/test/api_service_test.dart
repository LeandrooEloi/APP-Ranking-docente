import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ranking_docente/core/format.dart';
import 'package:ranking_docente/services/api_service.dart';
import 'package:ranking_docente/services/data_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _item(int pos) => {
      'position': pos,
      'id': pos,
      'name': 'Docente $pos',
      'department': 'Depto',
      'dimension': 'geral',
      'score': 9.5,
      'final_score': 9.5,
      'rating': 5,
      'is_partial': false,
      'teaching_score': 9.0,
      'research_score': 9.5,
      'extension_score': null,
      'dimensions_used': ['ensino', 'pesquisa'],
    };

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ranking interpreta envelope, paginação e campos nulos', () async {
    final api = ApiService(
        client: MockClient((req) async {
      expect(req.url.path, '/ranking');
      expect(req.url.queryParameters['dimension'], 'ensino');
      return _json({
        'data': [_item(1), _item(2)],
        'meta': {'page': 1, 'limit': 20, 'total': 40, 'pages': 2}
      });
    }));
    final r = await api.ranking(dimension: 'ensino');
    expect(r.data.items.length, 2);
    expect(r.data.items.first.extensionScore, isNull);
    expect(r.data.meta.hasMore, isTrue);
    expect(r.fromCache, isFalse);
  });

  test('erro da API usa a mensagem padronizada', () async {
    final api = ApiService(
        client: MockClient((_) async => _json({
              'error': {'code': 'not_found', 'message': 'Docente 9 não encontrado.'}
            }, 404)));
    expect(api.teacher(9), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Docente 9 não encontrado.')));
  });

  test('sem conexão e sem cache: ApiException amigável', () async {
    final api = ApiService(client: MockClient((_) async => throw Exception('offline')));
    expect(api.overview(), throwsA(isA<ApiException>()));
  });

  test('sem conexão com cache: serve dados salvos e sinaliza fromCache', () async {
    final payload = {
      'data': [_item(1)],
      'meta': {'page': 1, 'limit': 10, 'total': 1, 'pages': 1}
    };
    var online = true;
    final api = ApiService(client: MockClient((_) async {
      if (!online) throw Exception('offline');
      return _json(payload);
    }));
    final first = await api.ranking(limit: 10, cache: true);
    expect(first.fromCache, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 50)); // grava cache
    online = false;
    final second = await api.ranking(limit: 10, cache: true);
    expect(second.fromCache, isTrue);
    expect(second.data.items.single.name, 'Docente 1');
  });

  test('formatação pt-BR', () {
    expect(fmtScore(9.456), '9,46');
    expect(fmtScore(null), '—');
    expect(fmtInt(2865), '2.865');
    expect(fmtInt(1234567), '1.234.567');
  });
}
