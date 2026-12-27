import 'package:flutter_test/flutter_test.dart';
import 'package:cvmatch/models/cv_skill.dart';
import 'package:cvmatch/models/history_item.dart';
import 'package:cvmatch/models/match_result.dart';

void main() {
  test('MatchResult lit degraded, analysis_id et fabrique un resume', () {
    final r = MatchResult.fromJson({
      'score': 50.0,
      'breakdown': {'langages': 50},
      'matched': ['python'],
      'missing': [
        {
          'name': 'spark',
          'importance': 1.0,
          'similarity': 0.1,
          'best_cv_match': null,
        },
      ],
      'degraded': true,
      'analysis_id': 'abc',
    });
    expect(r.degraded, true);
    expect(r.analysisId, 'abc');
    expect(r.missing.first.bestCvMatch, isNull);
    final s = r.summary('Data Engineer', [AdviceItem('T', 'A', '', 'haute')]);
    expect(s, contains('Score : 50%'));
    expect(s, contains('spark'));
  });

  test('AdviceItem tolere les champs absents', () {
    final a = AdviceItem.fromJson({'title': 'x', 'action': 'y'});
    expect(a.priority, 'moyenne');
    expect(a.example, '');
  });

  test('CvSkill et HistoryItem', () {
    expect(CvSkill.fromJson({'name': 'sql'}).level, 'confirmé');
    final h = HistoryItem.fromJson({
      'id': '1',
      'created_at': '2026-12-26T21:57:00',
      'score': 72,
      'offer_title': 'Dev',
      'cv_filename': 'cv.pdf',
    });
    expect(h.day, '2026-12-26');
    expect(h.score, 72.0);
  });
}
