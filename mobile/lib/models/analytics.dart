double? _d(Object? v) => v == null ? null : (v as num).toDouble();

class DepartmentStat {
  final String department;
  final int teachers, evaluated;
  final double? averageScore;
  DepartmentStat.fromJson(Map<String, dynamic> j)
      : department = j['department'],
        teachers = j['teachers'],
        evaluated = j['evaluated'],
        averageScore = _d(j['average_score']);
}

class ScoreBin {
  final String label;
  final int count;
  ScoreBin.fromJson(Map<String, dynamic> j)
      : label = j['label'],
        count = j['count'];
}

class Overview {
  final int totalTeachers, evaluatedTeachers, partialTeachers;
  final double? averageScore;
  final Map<String, int> starDistribution, dimensionCoverage;
  final Map<String, double?> dimensionAverages;
  final List<ScoreBin> scoreDistribution;
  final List<DepartmentStat> departments;
  final DateTime? lastCalculatedAt;

  Overview.fromJson(Map<String, dynamic> j)
      : totalTeachers = j['total_teachers'],
        evaluatedTeachers = j['evaluated_teachers'],
        partialTeachers = j['partial_teachers'],
        averageScore = _d(j['average_score']),
        starDistribution = Map<String, int>.from(j['star_distribution']),
        dimensionCoverage = Map<String, int>.from(j['dimension_coverage']),
        dimensionAverages = {
          for (final e in (j['dimension_averages'] as Map).entries) e.key as String: _d(e.value)
        },
        scoreDistribution =
            (j['score_distribution'] as List).map((e) => ScoreBin.fromJson(e)).toList(),
        departments = (j['departments'] as List).map((e) => DepartmentStat.fromJson(e)).toList(),
        lastCalculatedAt =
            j['last_calculated_at'] == null ? null : DateTime.parse(j['last_calculated_at']);
}

class SourceInfo {
  final String name, sourceUrl, status;
  final String? datasetUpdatedAt, notes;
  final DateTime? lastImportedAt;
  final int recordsImported, recordsRejected;

  SourceInfo.fromJson(Map<String, dynamic> j)
      : name = j['name'],
        sourceUrl = j['source_url'],
        status = j['status'],
        datasetUpdatedAt = j['dataset_updated_at'],
        notes = j['notes'],
        lastImportedAt =
            j['last_imported_at'] == null ? null : DateTime.parse(j['last_imported_at']),
        recordsImported = j['records_imported'],
        recordsRejected = j['records_rejected'];
}

class Methodology {
  final String objective, formula, partialRule;
  final List<Map<String, dynamic>> dimensions, stars, researchIndicators, extensionTypes, sources;
  final List<String> limitations;
  final DateTime? lastCalculatedAt;

  Methodology.fromJson(Map<String, dynamic> j)
      : objective = j['objective'],
        formula = j['formula'],
        partialRule = j['partial_rule'],
        dimensions = List<Map<String, dynamic>>.from(j['dimensions']),
        stars = List<Map<String, dynamic>>.from(j['stars']),
        researchIndicators = List<Map<String, dynamic>>.from(j['research_indicators']),
        extensionTypes = List<Map<String, dynamic>>.from(j['extension_types']),
        sources = List<Map<String, dynamic>>.from(j['sources']),
        limitations = List<String>.from(j['limitations']),
        lastCalculatedAt =
            j['last_calculated_at'] == null ? null : DateTime.parse(j['last_calculated_at']);
}
