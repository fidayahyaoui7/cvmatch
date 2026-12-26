import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cvmatch/models/match_result.dart';
import 'package:cvmatch/providers/analysis_provider.dart';
import 'package:cvmatch/screens/home_screen.dart';
import 'package:cvmatch/screens/result_screen.dart';

Widget wrap(AnalysisProvider p, Widget child) => ChangeNotifierProvider.value(
    value: p, child: MaterialApp(home: child));

void main() {
  testWidgets("l'accueil s'affiche et le bouton Analyser est bloque sans CV",
      (tester) async {
    final p = AnalysisProvider();
    await tester.pumpWidget(wrap(p, const HomeScreen()));
    expect(find.text('ANALYSER'), findsOneWidget);
    expect(find.text('Importer mon CV (PDF)'), findsOneWidget);
    expect(find.text('Depuis un lien'), findsOneWidget);
    final btn = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(btn.onPressed, isNull);
  });

  testWidgets("l'ecran resultat affiche score, manquantes et conseils",
      (tester) async {
    final p = AnalysisProvider();
    p.result = MatchResult(
        72, {'langages': 70}, ['python'],
        [SkillGap('spark', 1.0, 0.1, 'python')],
        degraded: true);
    p.advice = [AdviceItem('Apprendre spark', 'Suivre un cours', 'Projet', 'haute')];
    await tester.pumpWidget(wrap(p, const ResultScreen()));
    await tester.pumpAndSettle();
    expect(find.text('72%'), findsOneWidget);
    expect(find.textContaining('Mode degrade'), findsOneWidget);
    await tester.tap(find.text('Manquantes'));
    await tester.pumpAndSettle();
    expect(find.text('spark'), findsOneWidget);
    await tester.tap(find.text('Conseils'));
    await tester.pumpAndSettle();
    expect(find.text('Apprendre spark'), findsOneWidget);
  });
}
