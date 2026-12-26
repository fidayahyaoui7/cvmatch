class CvSkill {
  final String name;
  final String level; // junior | confirmé | expert
  final String? evidence; // phrase du CV qui prouve la competence
  CvSkill(this.name, this.level, this.evidence);

  factory CvSkill.fromJson(Map<String, dynamic> j) =>
      CvSkill(j['name'], j['level'] ?? 'confirmé', j['evidence']);
}
