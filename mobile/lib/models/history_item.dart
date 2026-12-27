class HistoryItem {
  final String id, createdAt, offerTitle, cvFilename;
  final double score;
  HistoryItem(
    this.id,
    this.createdAt,
    this.score,
    this.offerTitle,
    this.cvFilename,
  );

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
    j['id'],
    j['created_at'] ?? '',
    (j['score'] as num).toDouble(),
    j['offer_title'] ?? '',
    j['cv_filename'] ?? '',
  );

  /// "2026-12-26T21:57:00" -> "2026-12-26"
  String get day =>
      createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt;
}
