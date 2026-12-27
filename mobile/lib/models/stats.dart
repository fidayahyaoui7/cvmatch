class TrendPoint {
  final String id, offerTitle, createdAt;
  final double score;
  TrendPoint(this.id, this.score, this.offerTitle, this.createdAt);

  factory TrendPoint.fromJson(Map<String, dynamic> j) => TrendPoint(
    j['id'],
    (j['score'] as num).toDouble(),
    j['offer_title'] ?? '',
    j['created_at'] ?? '',
  );
}

class MissingCount {
  final String name;
  final int count; // nombre d'offres qui la demandent
  MissingCount(this.name, this.count);
}

class Stats {
  final int offers;
  final double average, best;
  final List<TrendPoint> trend; // de la plus ancienne a la plus recente
  final List<MissingCount> topMissing;
  Stats(this.offers, this.average, this.best, this.trend, this.topMissing);

  static final empty = Stats(0, 0, 0, const [], const []);

  factory Stats.fromJson(Map<String, dynamic> j) => Stats(
    (j['offers'] as num).toInt(),
    (j['average'] as num).toDouble(),
    (j['best'] as num).toDouble(),
    ((j['trend'] ?? []) as List)
        .map((e) => TrendPoint.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    ((j['top_missing'] ?? []) as List)
        .map((e) => MissingCount(e['name'], (e['count'] as num).toInt()))
        .toList(),
  );
}
