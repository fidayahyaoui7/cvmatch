class SkillGap {
  final String name;
  final double importance;
  final double similarity;
  final String? bestCvMatch;
  SkillGap(this.name, this.importance, this.similarity, this.bestCvMatch);

  factory SkillGap.fromJson(Map<String, dynamic> j) => SkillGap(
      j['name'], (j['importance'] as num).toDouble(),
      (j['similarity'] as num).toDouble(), j['best_cv_match']);
}

class MatchResult {
  final double score;
  final Map<String, dynamic> breakdown;
  final List<String> matched;
  final List<SkillGap> missing;
  MatchResult(this.score, this.breakdown, this.matched, this.missing);

  factory MatchResult.fromJson(Map<String, dynamic> j) => MatchResult(
      (j['score'] as num).toDouble(),
      Map<String, dynamic>.from(j['breakdown']),
      List<String>.from(j['matched']),
      (j['missing'] as List).map((e) => SkillGap.fromJson(e)).toList());
}