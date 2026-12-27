import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cvmatch/models/match_result.dart';
import 'package:cvmatch/providers/analysis_provider.dart';
import 'package:cvmatch/screens/home_screen.dart';
import 'package:cvmatch/screens/result_screen.dart';
import 'package:cvmatch/models/history_item.dart';
import 'package:cvmatch/models/stats.dart';
import 'package:cvmatch/screens/root_shell.dart';
import 'package:cvmatch/theme.dart';

Widget wrap(AnalysisProvider p, Widget child) => ChangeNotifierProvider.value(
  value: p,
  child: MaterialApp(home: child),
);

void main() {
  testWidgets("l'accueil s'affiche et le bouton Analyser est bloque sans CV", (
    tester,
  ) async {
    final p = AnalysisProvider();
    await tester.pumpWidget(wrap(p, const HomeScreen()));
    expect(find.text('Choisir un fichier'), findsOneWidget);
    await tester.ensureVisible(find.text('Saisir une offre manuellement'));
    await tester.tap(find.text('Saisir une offre manuellement'));
    await tester.pumpAndSettle();
    final btn = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Analyser la correspondance'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
    );
    expect(btn.onPressed, isNull);
    await tester.scrollUntilVisible(
      find.text('Depuis un lien'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets("l'ecran resultat affiche score, manquantes et conseils", (
    tester,
  ) async {
    final p = AnalysisProvider();
    p.result = MatchResult(72, {'langages': 70}, ['python'], [
      SkillGap('spark', 1.0, 0.1, 'python'),
    ], degraded: true);
    p.advice = [
      AdviceItem('Apprendre spark', 'Suivre un cours', 'Projet', 'haute'),
    ];
    await tester.pumpWidget(wrap(p, const ResultScreen()));
    await tester.pumpAndSettle();
    expect(find.text('72%'), findsOneWidget);
    expect(find.textContaining('Mode dégradé'), findsOneWidget);
    await tester.tap(find.text('Manquantes'));
    await tester.pumpAndSettle();
    expect(find.text('spark'), findsOneWidget);
    await tester.tap(find.text('Conseils'));
    await tester.pumpAndSettle();
    expect(find.text('Apprendre spark'), findsOneWidget);
  });

  // Petit telephone + theme sombre : aucun debordement sur les quatre onglets.
  testWidgets('tableau de bord et navigation sur petit ecran', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const long = 'Développeur Full Stack senior React et Node.js (H/F) à Tunis';
    final p = AnalysisProvider()
      ..cvId = 'x'
      ..fileName = 'mon-cv-avec-un-nom-de-fichier-vraiment-tres-long.pdf'
      ..stats = Stats(
        12,
        63,
        88,
        [
          TrendPoint('1', 40, long, '2026-12-01T10:00:00'),
          TrendPoint('2', 72, long, '2026-12-20T10:00:00'),
        ],
        [MissingCount('kubernetes', 7)],
      )
      ..history = [HistoryItem('1', '2026-12-20T10:00:00', 72, long, 'cv.pdf')];
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: p,
          child: MaterialApp(
            theme: buildTheme(brightness),
            home: const RootShell(),
          ),
        ),
      );
      for (final tab in [0, 1, 2, 3]) {
        p.goTo(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      p.goTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Commencer'), findsOneWidget);
      expect(find.text('Offres analysées'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('kubernetes'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.scrollUntilVisible(
        find.text('Activité récente'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
    }
  });
}
