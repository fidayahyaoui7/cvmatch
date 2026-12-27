import 'package:flutter_test/flutter_test.dart';
import 'package:cvmatch/models/match_result.dart';

void main() {
  test('MatchResult.fromJson lit la reponse de /match', () {
    final r = MatchResult.fromJson({
      'score': 72.4,
      'breakdown': {'techniques': 64},
      'matched': ['python'],
      'missing': [
        {
          'name': 'spark',
          'importance': 0.8,
          'similarity': 0.41,
          'best_cv_match': 'python',
        },
      ],
    });
    expect(r.score, 72.4);
    expect(r.matched, ['python']);
    expect(r.missing.first.name, 'spark');
  });
}
