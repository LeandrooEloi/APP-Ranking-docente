double? _d(Object? v) => v == null ? null : (v as num).toDouble();

class PeerComparison {
  final String? department;
  final int? departmentPosition;
  final int departmentTotal;
  final double percentileTop;
  final double? departmentAvgFinal, departmentAvgTeaching, departmentAvgResearch, departmentAvgExtension;
  final double? ufrnAvgFinal, ufrnAvgTeaching, ufrnAvgResearch, ufrnAvgExtension;

  PeerComparison.fromJson(Map<String, dynamic> j)
      : department = j['department'],
        departmentPosition = j['department_position'],
        departmentTotal = j['department_total'] ?? 0,
        percentileTop = _d(j['percentile_top']) ?? 100.0,
        departmentAvgFinal = _d(j['department_avg_final']),
        departmentAvgTeaching = _d(j['department_avg_teaching']),
        departmentAvgResearch = _d(j['department_avg_research']),
        departmentAvgExtension = _d(j['department_avg_extension']),
        ufrnAvgFinal = _d(j['ufrn_avg_final']),
        ufrnAvgTeaching = _d(j['ufrn_avg_teaching']),
        ufrnAvgResearch = _d(j['ufrn_avg_research']),
        ufrnAvgExtension = _d(j['ufrn_avg_extension']);

  double? deptAvgFor(String dim) => switch (dim) {
        'ensino' => departmentAvgTeaching,
        'pesquisa' => departmentAvgResearch,
        'extensao' => departmentAvgExtension,
        _ => departmentAvgFinal,
      };

  double? ufrnAvgFor(String dim) => switch (dim) {
        'ensino' => ufrnAvgTeaching,
        'pesquisa' => ufrnAvgResearch,
        'extensao' => ufrnAvgExtension,
        _ => ufrnAvgFinal,
      };
}

class ScoreSummary {
  final double? teachingScore, researchScore, extensionScore;
  final double finalScore;
  final int rating, rankingPosition, totalRanked;
  final bool isPartial;
  final List<String> dimensionsUsed, dimensionsMissing;
  final DateTime calculatedAt;
  final PeerComparison? peerComparison;

  ScoreSummary.fromJson(Map<String, dynamic> j)
      : teachingScore = _d(j['teaching_score']),
        researchScore = _d(j['research_score']),
        extensionScore = _d(j['extension_score']),
        finalScore = _d(j['final_score'])!,
        rating = j['rating'],
        rankingPosition = j['ranking_position'],
        totalRanked = j['total_ranked'],
        isPartial = j['is_partial'],
        dimensionsUsed = List<String>.from(j['dimensions_used']),
        dimensionsMissing = List<String>.from(j['dimensions_missing']),
        calculatedAt = DateTime.parse(j['calculated_at']),
        peerComparison = j['peer_comparison'] == null ? null : PeerComparison.fromJson(j['peer_comparison']);

  double? scoreOf(String dim) => switch (dim) {
        'ensino' => teachingScore,
        'pesquisa' => researchScore,
        'extensao' => extensionScore,
        _ => finalScore,
      };
}

class TeacherProfile {
  final int id;
  final String name;
  final String? formation, department, category, functionalClass, bond, workload;
  final ScoreSummary? score;

  TeacherProfile.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name'],
        formation = j['formation'],
        department = j['department'],
        category = j['category'],
        functionalClass = j['functional_class'],
        bond = j['bond'],
        workload = j['workload'],
        score = j['score'] == null ? null : ScoreSummary.fromJson(j['score']);
}

class DimensionDetail {
  final String key, label;
  final double weight;
  final double? effectiveWeight, score;
  final bool available;
  final int? position;
  final int totalRanked;
  final String? reasonUnavailable;

  DimensionDetail.fromJson(Map<String, dynamic> j)
      : key = j['key'],
        label = j['label'],
        weight = _d(j['weight'])!,
        effectiveWeight = _d(j['effective_weight']),
        score = _d(j['score']),
        available = j['available'],
        position = j['position'],
        totalRanked = j['total_ranked'],
        reasonUnavailable = j['reason_unavailable'];
}

class TeachingItem {
  final int year, period, classesCount, studentsCount;
  final double? posture, performance, selfEvaluation;

  TeachingItem.fromJson(Map<String, dynamic> j)
      : year = j['year'],
        period = j['period'],
        classesCount = j['classes_count'],
        studentsCount = j['students_count'],
        posture = _d(j['professional_posture']),
        performance = _d(j['professional_performance']),
        selfEvaluation = _d(j['student_self_evaluation']);
}

class ResearchTypeItem {
  final String indicatorType, label;
  final int quantity;
  final double weight, points;

  ResearchTypeItem.fromJson(Map<String, dynamic> j)
      : indicatorType = j['indicator_type'],
        label = j['label'],
        quantity = j['quantity'],
        weight = _d(j['weight'])!,
        points = _d(j['points'])!;
}

class ExtensionYear {
  final int year, activityCount, productCount;
  ExtensionYear.fromJson(Map<String, dynamic> j)
      : year = j['year'],
        activityCount = j['activity_count'],
        productCount = j['product_count'];
}

class TeacherScores {
  final int teacherId;
  final String name;
  final ScoreSummary? summary;
  final List<DimensionDetail> dimensions;
  // ensino
  final bool teachingAvailable;
  final double? teachingAverage;
  final int totalStudents;
  final List<TeachingItem> history;
  // pesquisa
  final bool researchAvailable;
  final double? researchPoints;
  final List<ResearchTypeItem> researchByType;
  final Map<int, double> researchByYear;
  // extensão
  final bool extensionAvailable;
  final int totalActivities, totalProducts;
  final double? extensionPoints;
  final List<ExtensionYear> extensionByYear;

  TeacherScores.fromJson(Map<String, dynamic> j)
      : teacherId = j['teacher_id'],
        name = j['name'],
        summary = j['summary'] == null ? null : ScoreSummary.fromJson(j['summary']),
        dimensions = (j['dimensions'] as List).map((e) => DimensionDetail.fromJson(e)).toList(),
        teachingAvailable = j['teaching']['available'],
        teachingAverage = _d(j['teaching']['weighted_average']),
        totalStudents = j['teaching']['total_students'],
        history = (j['teaching']['history'] as List).map((e) => TeachingItem.fromJson(e)).toList(),
        researchAvailable = j['research']['available'],
        researchPoints = _d(j['research']['total_points']),
        researchByType =
            (j['research']['by_type'] as List).map((e) => ResearchTypeItem.fromJson(e)).toList(),
        researchByYear = {
          for (final e in j['research']['by_year'] as List) e['year'] as int: _d(e['points'])!
        },
        extensionAvailable = j['extension']['available'],
        totalActivities = j['extension']['total_activities'],
        totalProducts = j['extension']['total_products'],
        extensionPoints = _d(j['extension']['points']),
        extensionByYear =
            (j['extension']['by_year'] as List).map((e) => ExtensionYear.fromJson(e)).toList();
}
