import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/match_result.dart';
import '../providers/analysis_provider.dart';
import '../theme.dart';
import '../widgets/breakdown_bars.dart';
import '../widgets/notice_banner.dart';
import '../widgets/score_gauge.dart';
import '../widgets/section.dart';
import '../widgets/soft.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final r = p.result;
    if (r == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Résultat')),
        body: const Center(child: Text('Aucun résultat.')),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            p.offerTitle ?? 'Résultat',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'Copier le résumé',
              icon: const Icon(Icons.copy),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(
                  ClipboardData(
                    text: r.summary(p.offerTitle ?? 'Offre', p.advice),
                  ),
                );
                messenger.showSnackBar(
                  const SnackBar(content: Text('Résumé copié')),
                );
              },
            ),
            IconButton(
              tooltip: 'Exporter en PDF',
              icon: const Icon(Icons.ios_share),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final message = await p.exportReport();
                if (message != null) {
                  messenger.showSnackBar(SnackBar(content: Text(message)));
                }
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Score'),
              Tab(text: 'Manquantes'),
              Tab(text: 'Conseils'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _ScoreTab(result: r),
              _MissingTab(result: r),
              _AdviceTab(advice: p.advice, degraded: r.degraded),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreTab extends StatelessWidget {
  final MatchResult result;
  const _ScoreTab({required this.result});

  void _explain(BuildContext context) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Text(
          "Chaque compétence demandée par l'offre reçoit un poids : les "
          'exigences comptent plus que les « un plus ».\n\n'
          '• Présente dans votre CV : 100 %\n'
          '• Déduite (PostgreSQL implique SQL) : 100 %\n'
          '• Technologie proche (MySQL pour PostgreSQL) : 40 %\n'
          '• Absente : 0 %\n\n'
          'Le score est la moyenne pondérée. Il mesure les compétences '
          "techniques, pas l'expérience ni les diplômes.",
        ),
      ),
    ),
  );

  IconData _verdictIcon(double score) => score >= 75
      ? Icons.emoji_events
      : (score >= 50 ? Icons.thumb_up : Icons.fitness_center);

  @override
  Widget build(BuildContext context) {
    final n = result.requiredCount;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (result.degraded)
          const NoticeBanner(
            text:
                "Mode dégradé : l'IA est indisponible, le score repose sur "
                'les compétences connues du dictionnaire.',
          ),
        if (n < 3)
          NoticeBanner(
            text:
                "Seulement $n compétence(s) détectée(s) dans l'offre : "
                'score indicatif.',
          ),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.primary
                  .withValues(alpha: 0.07),
            ),
            child: ScoreGauge(
              score: result.score,
              size: 170,
              caption: 'Score de\ncompatibilité',
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary
                .withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(
                _verdictIcon(result.score),
                size: 34,
                color: const Color(0xFFF59E0B),
              ),
              const SizedBox(height: 6),
              Text(
                scoreLabel(result.score),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scoreColor(context, result.score),
                ),
              ),
              const SizedBox(height: 4),
              Text('${result.matched.length} compétences acquises sur $n'),
              TextButton.icon(
                onPressed: () => _explain(context),
                icon: const Icon(Icons.help_outline, size: 18),
                label: const Text('Comment est calculé ce score ?'),
              ),
            ],
          ),
        ),
        Section(
          title: "Détails de l'analyse",
          icon: Icons.bar_chart_rounded,
          child: BreakdownBars(breakdown: result.breakdown),
        ),
        Section(
          title: 'Compétences acquises',
          icon: Icons.verified_outlined,
          child: result.matched.isEmpty
              ? const Text(
                  "Aucune compétence de l'offre trouvée dans votre CV.",
                )
              : Wrap(
                  spacing: 8,
                  children: result.matched
                      .map(
                        (m) => Chip(
                          avatar: Icon(
                            Icons.check,
                            size: 16,
                            color: goodColor(context),
                          ),
                          label: Text(
                            result.via[m] == null
                                ? m
                                : '$m (via ${result.via[m]})',
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        Builder(
          builder: (context) => FilledButton.icon(
            onPressed: () => DefaultTabController.of(context).animateTo(1),
            icon: const Icon(Icons.arrow_forward),
            iconAlignment: IconAlignment.end,
            label: const Text('Voir les compétences manquantes'),
          ),
        ),
      ],
    );
  }
}

class _MissingTab extends StatelessWidget {
  final MatchResult result;
  const _MissingTab({required this.result});

  Widget _card(BuildContext context, SkillGap g) {
    final close = g.similarity > 0 && g.bestCvMatch != null;
    final color = close ? warnColor(context) : badColor(context);
    return Card(
      child: ListTile(
        leading: IconBubble(
          close ? Icons.compare_arrows : Icons.close,
          color: color,
        ),
        title: Text(
          g.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          close
              ? 'Vous avez ${g.bestCvMatch}, une technologie proche : compte pour '
                    '${(g.similarity * 100).round()} %.'
              : 'Absente de votre CV.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (result.missing.isEmpty) {
      return const EmptyState(
        title: 'Bravo !',
        text: 'Aucune compétence manquante.',
        badge: Icons.check,
      );
    }
    final musts = result.missing.where((g) => !g.bonus).toList();
    final extras = result.missing.where((g) => g.bonus).toList();
    Widget title(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (musts.isNotEmpty) title('Demandées par l\'offre'),
        ...musts.map((g) => _card(context, g)),
        if (extras.isNotEmpty) title('Appréciées (« un plus »)'),
        ...extras.map((g) => _card(context, g)),
      ],
    );
  }
}

class _AdviceTab extends StatelessWidget {
  final List<AdviceItem> advice;
  final bool degraded;
  const _AdviceTab({required this.advice, required this.degraded});

  Color _color(BuildContext c, String p) => p == 'haute'
      ? badColor(c)
      : p == 'basse'
      ? goodColor(c)
      : warnColor(c);

  @override
  Widget build(BuildContext context) {
    if (advice.isEmpty) {
      return const EmptyState(
        title: 'Conseils indisponibles',
        text: "Les conseils n'ont pas pu être chargés. Relancez l'analyse.",
        badge: Icons.refresh,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (degraded)
          const NoticeBanner(
            text: "Analyse faite en mode dégradé : les conseils peuvent être génériques.",
          ),
        ...advice.map(
          (a) => Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconBubble(
                        Icons.lightbulb_outline,
                        color: Theme.of(context).colorScheme.primary,
                        size: 36,
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _color(
                            context,
                            a.priority,
                          ).withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Priorité ${a.priority}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _color(context, a.priority),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(a.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(a.action),
                  if (a.example.isNotEmpty)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary
                            .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(a.example),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
