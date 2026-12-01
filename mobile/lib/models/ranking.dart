double? _d(Object? v) => v == null ? null : (v as num).toDouble();

class PageMeta {
  final int page, limit, total, pages;
  const PageMeta(this.page, this.limit, this.total, this.pages);
  factory PageMeta.fromJson(Map<String, dynamic> j) =>
      PageMeta(j['page'], j['limit'], j['total'], j['pages']);
  bool get hasMore => page < pages;
}

class Paged<T> {
  final List<T> items;
  final PageMeta meta;
  const Paged(this.items, this.meta);
}

class RankingItem {
  final int position, id, rating;
  final String name, dimension;
  final String? department;
  final double score, finalScore;
  final bool isPartial;
  final double? teachingScore, researchScore, extensionScore;
  final List<String> dimensionsUsed;

  const RankingItem({
    required this.position,
    required this.id,
    required this.rating,
    required this.name,
    required this.dimension,
    required this.department,
    required this.score,
    required this.finalScore,
    required this.isPartial,
    required this.teachingScore,
    required this.researchScore,
    required this.extensionScore,
    required this.dimensionsUsed,
  });

  factory RankingItem.fromJson(Map<String, dynamic> j) => RankingItem(
        position: j['position'],
        id: j['id'],
        rating: j['rating'],
        name: j['name'],
        dimension: j['dimension'],
        department: j['department'],
        score: _d(j['score'])!,
        finalScore: _d(j['final_score'])!,
        isPartial: j['is_partial'],
        teachingScore: _d(j['teaching_score']),
        researchScore: _d(j['research_score']),
        extensionScore: _d(j['extension_score']),
        dimensionsUsed: List<String>.from(j['dimensions_used']),
      );
}

class Department {
  final String name;
  final int teachers;
  const Department(this.name, this.teachers);
  factory Department.fromJson(Map<String, dynamic> j) =>
      Department(j['name'], j['teachers']);
}
