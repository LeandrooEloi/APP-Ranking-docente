import '../models/analytics.dart';
import '../models/ranking.dart';
import '../models/teacher.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

/// Resposta com indicação de que veio do cache local (API indisponível).
class Fetched<T> {
  final T data;
  final bool fromCache;
  const Fetched(this.data, {this.fromCache = false});
}

/// Fonte de dados do app. Implementações: [LocalDataService] (dados embutidos, padrão)
/// e `ApiService` (backend REST, opcional via --dart-define=API_URL=...).
abstract class DataService {
  Future<Fetched<Paged<RankingItem>>> ranking({
    String dimension,
    String? search,
    String? department,
    String order,
    int page,
    int limit,
    bool cache,
  });
  Future<Fetched<List<Department>>> departments();
  Future<Fetched<Overview>> overview();
  Future<Fetched<Methodology>> methodology();
  Future<Fetched<List<SourceInfo>>> sources();
  Future<TeacherProfile> teacher(int id);
  Future<TeacherScores> teacherScores(int id);
}
