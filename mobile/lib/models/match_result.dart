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
  final bool degraded; // true : le LLM etait indisponible (mode degrade)
  final String? analysisId;
  MatchResult(this.score, this.breakdown, this.matched, this.missing,
      {this.degraded = false, this.analysisId});

  factory MatchResult.fromJson(Map<String, dynamic> j) => MatchResult(
      (j['score'] as num).toDouble(),
      Map<String, dynamic>.from(j['breakdown'] ?? {}),
      List<String>.from(j['matched'] ?? []),
      ((j['missing'] ?? []) as List).map((e) => SkillGap.fromJson(e)).toList(),
      degraded: j['degraded'] == true,
      analysisId: j['analysis_id']);

  /// Resume texte (copie dans le presse-papiers).
  String summary(String offerTitle, List<AdviceItem> advice) {
    final b = StringBuffer('CVMatch - $offerTitle\nScore : ${score.round()}%\n');
    b.writeln('Acquises : ${matched.isEmpty ? "aucune" : matched.join(", ")}');
    b.writeln(
        'Manquantes : ${missing.isEmpty ? "aucune" : missing.map((g) => g.name).join(", ")}');
    for (final a in advice) {
      b.writeln('- ${a.title} : ${a.action}');
    }
    return b.toString();
  }
}

class AdviceItem {
  final String title, action, example, priority;
  AdviceItem(this.title, this.action, this.example, this.priority);

  factory AdviceItem.fromJson(Map<String, dynamic> j) => AdviceItem(
      '${j['title'] ?? ''}',
      '${j['action'] ?? ''}',
      '${j['example'] ?? ''}',
      '${j['priority'] ?? 'moyenne'}');
}
