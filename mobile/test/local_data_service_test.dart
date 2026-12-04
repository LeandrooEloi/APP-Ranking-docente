import 'package:flutter_test/flutter_test.dart';
import 'package:ranking_docente/services/data_service.dart';
import 'package:ranking_docente/services/local_data_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final svc = LocalDataService();

  test('ranking geral ordenado, paginado e com posições globais', () async {
    final r = (await svc.ranking(limit: 10)).data;
    expect(r.items.length, 10);
    expect(r.meta.total, greaterThan(2000));
    expect([for (final i in r.items) i.position], List.generate(10, (i) => i + 1));
    final s = [for (final i in r.items) i.finalScore];
    expect(s, [...s]..sort((a, b) => b.compareTo(a)));
    expect((await svc.ranking(limit: 10, page: 2)).data.items.first.position, 11);
  });

  test('dimensões, ordem asc e busca sem acento mantendo posição global', () async {
    final e = (await svc.ranking(dimension: 'ensino', limit: 5)).data.items;
    expect(e.every((i) => i.teachingScore != null && i.score == i.teachingScore), isTrue);
    final asc = (await svc.ranking(order: 'asc', limit: 1)).data;
    expect(asc.items.single.position, asc.meta.total);
    final top = (await svc.ranking(limit: 1)).data.items.single;
    final hit = (await svc.ranking(search: top.name.split(' ').first.toUpperCase())).data.items
        .firstWhere((i) => i.id == top.id);
    expect(hit.position, 1);
  });

  test('filtro por unidade, perfil, notas e fontes', () async {
    final dep = (await svc.departments()).data.first.name;
    final r = (await svc.ranking(department: dep, limit: 50)).data.items;
    expect(r, isNotEmpty);
    expect(r.every((i) => i.department == dep), isTrue);
    final id = r.first.id;
    final p = await svc.teacher(id);
    final s = await svc.teacherScores(id);
    expect(p.score!.rankingPosition, r.first.position);
    expect(p.score!.peerComparison, isNotNull);
    expect(p.score!.peerComparison!.departmentTotal, greaterThan(0));
    expect(s.dimensions.map((d) => d.key), ['ensino', 'pesquisa', 'extensao']);
    expect((await svc.sources()).data, isNotEmpty);
    expect((await svc.overview()).data.evaluatedTeachers, greaterThan(0));
    expect((await svc.methodology()).data.limitations, isNotEmpty);
    expect(() => svc.teacher(99999999), throwsA(isA<ApiException>()));
  });
}
