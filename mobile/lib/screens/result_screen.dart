import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/match_result.dart';
import '../providers/analysis_provider.dart';
import '../widgets/breakdown_bars.dart';
import '../widgets/notice_banner.dart';
import '../widgets/score_gauge.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final r = p.result;
    if (r == null) {
      return Scaffold(
          appBar: AppBar(title: const Text('Resultat')),
          body: const Center(child: Text('Aucun resultat.')));
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(p.offerTitle ?? 'Resultat', overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: 'Copier le resume',
              icon: const Icon(Icons.copy),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(
                    text: r.summary(p.offerTitle ?? 'Offre', p.advice)));
                messenger.showSnackBar(
                    const SnackBar(content: Text('Resume copie')));
              },
            ),
          ],
          bottom: const TabBar(tabs: [
            Tab(text: 'Score'),
            Tab(text: 'Manquantes'),
            Tab(text: 'Conseils'),
          ]),
        ),
        body: SafeArea(
          child: TabBarView(children: [
            _ScoreTab(result: r),
            _MissingTab(result: r),
            _AdviceTab(advice: p.advice, degraded: r.degraded),
          ]),
        ),
      ),
    );
  }
}

class _ScoreTab extends StatelessWidget {
  final MatchResult result;
  const _ScoreTab({required this.result});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (result.degraded)
        const NoticeBanner(
            text: "Mode degrade : l'IA est indisponible, le score repose sur "
                'les competences connues du dictionnaire.'),
      Center(child: ScoreGauge(score: result.score)),
      const SizedBox(height: 20),
      Text('Detail par domaine', style: t.titleMedium),
      const SizedBox(height: 8),
      BreakdownBars(breakdown: result.breakdown),
      const SizedBox(height: 16),
      Text('Competences acquises', style: t.titleMedium),
      const SizedBox(height: 8),
      result.matched.isEmpty
          ? const Text('Aucune competence de l\'offre trouvee dans votre CV.')
          : Wrap(
              spacing: 6,
              children: result.matched
                  .map((m) => Chip(
                      avatar: const Icon(Icons.check,
                          size: 16, color: Color(0xFF1B998B)),
                      label: Text(m),
                      backgroundColor: const Color(0xFFE7F6F4)))
                  .toList()),
    ]);
  }
}

class _MissingTab extends StatelessWidget {
  final MatchResult result;
  const _MissingTab({required this.result});

  @override
  Widget build(BuildContext context) {
    if (result.missing.isEmpty) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Aucune competence manquante. Bravo !',
                  textAlign: TextAlign.center)));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text("Classees par importance dans l'offre."),
      const SizedBox(height: 8),
      ...result.missing.map((g) => Card(
            child: ListTile(
              leading: const Icon(Icons.close, color: Color(0xFFD1495B)),
              title: Text(g.name),
              subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                        value: g.importance.clamp(0.0, 1.0).toDouble(),
                        minHeight: 6,
                        color: const Color(0xFFD1495B),
                        borderRadius: BorderRadius.circular(3)),
                    if (g.bestCvMatch != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                            'Le plus proche dans votre CV : ${g.bestCvMatch}'),
                      ),
                  ]),
            ),
          )),
    ]);
  }
}

class _AdviceTab extends StatelessWidget {
  final List<AdviceItem> advice;
  final bool degraded;
  const _AdviceTab({required this.advice, required this.degraded});

  Color _color(String p) => p == 'haute'
      ? const Color(0xFFD1495B)
      : p == 'basse'
          ? const Color(0xFF1B998B)
          : const Color(0xFFF28F3B);

  @override
  Widget build(BuildContext context) {
    if (advice.isEmpty) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  "Les conseils n'ont pas pu etre charges. Relancez l'analyse.",
                  textAlign: TextAlign.center)));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (degraded)
        const NoticeBanner(
            text: "Conseils generiques : l'IA est indisponible pour le moment."),
      ...advice.map((a) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(a.title,
                              style: Theme.of(context).textTheme.titleSmall)),
                      Chip(
                          label: Text(a.priority,
                              style: const TextStyle(fontSize: 11)),
                          side: BorderSide(color: _color(a.priority))),
                    ]),
                    Text(a.action),
                    if (a.example.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(a.example,
                            style: const TextStyle(fontStyle: FontStyle.italic)),
                      ),
                  ]),
            ),
          )),
    ]);
  }
}
