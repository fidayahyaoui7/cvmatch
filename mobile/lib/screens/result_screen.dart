import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/analysis_provider.dart';
import '../widgets/score_gauge.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final r = p.result!;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Resultat')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: ScoreGauge(score: r.score)),
        const SizedBox(height: 20),
        Text('Competences acquises', style: t.titleMedium),
        const SizedBox(height: 8),
        Wrap(
            spacing: 6,
            children: r.matched
                .map((m) => Chip(
                    label: Text(m), backgroundColor: const Color(0xFFE7F6F4)))
                .toList()),
      ]),
    );
  }
}
