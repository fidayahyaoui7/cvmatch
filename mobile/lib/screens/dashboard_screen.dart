import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/stats.dart';
import '../providers/analysis_provider.dart';
import '../theme.dart';
import '../widgets/illustration.dart';
import '../widgets/notice_banner.dart';
import '../widgets/section.dart';
import 'history_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final s = p.stats;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: p.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const _Header(),
            const SizedBox(height: 16),
            _Hero(stats: s),
            const SizedBox(height: 18),
            if (p.error != null)
              NoticeBanner(
                text: p.error!,
                isError: true,
                onClose: p.clearError,
              ),
            if (p.offline)
              const NoticeBanner(
                text:
                    'Serveur injoignable. Vérifiez son adresse dans '
                    'Profil, puis tirez vers le bas pour actualiser.',
              ),
            if (s.offers == 0) ...[
              _Steps(hasCv: p.cvId != null),
            ] else ...[
              const _Heading(Icons.bar_chart_rounded, 'Vos statistiques'),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Tile(
                      label: 'Offres analysées',
                      value: '${s.offers}',
                      icon: Icons.description,
                      tint: brandStart,
                    ),
                    const SizedBox(width: 10),
                    _Tile(
                      label: 'Meilleur score',
                      value: '${s.best.round()}%',
                      icon: Icons.star_rounded,
                      tint: const Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 10),
                    _Tile(
                      label: 'Score moyen',
                      value: '${s.average.round()}%',
                      icon: Icons.track_changes,
                      tint: const Color(0xFF8B5CF6),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (s.trend.length > 1)
                Section(
                  title: 'Évolution de vos scores',
                  icon: Icons.show_chart,
                  child: _TrendChart(points: s.trend),
                ),
              if (s.topMissing.isNotEmpty)
                Section(
                  title: 'À apprendre en priorité',
                  icon: Icons.school_outlined,
                  child: _TopMissing(items: s.topMissing, offers: s.offers),
                ),
            ],
            _CvCard(provider: p),
            if (p.history.isNotEmpty)
              Section(
                title: 'Activité récente',
                icon: Icons.history,
                trailing: TextButton(
                  onPressed: () => p.goTo(2),
                  child: const Text('Tout voir'),
                ),
                child: Column(
                  children: p.history
                      .take(3)
                      .map((h) => HistoryTile(item: h))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: brandGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.work_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'CVMatch',
              style: t.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              'Bonjour !',
              style: t.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.waving_hand, color: Color(0xFFF59E0B)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Analysez vos CV et découvrez votre compatibilité avec les offres.',
          style: t.textTheme.bodyMedium?.copyWith(
            color: t.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  final Stats stats;
  const _Hero({required this.stats});

  @override
  Widget build(BuildContext context) {
    final last = stats.trend.isEmpty ? null : stats.trend.last;
    const white = TextStyle(color: Colors.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: brandStart.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analyser votre CV',
                  style: white.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  last == null
                      ? 'Obtenez un score de compatibilité en quelques secondes.'
                      : 'Dernière offre : ${last.offerTitle} (${last.score.round()}%)',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: white,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: brandStart,
                  ),
                  onPressed: () => context.read<AnalysisProvider>().goTo(1),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Commencer'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const CvIllustration(size: 100, badge: Icons.check),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Heading(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(
          text,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _Steps extends StatelessWidget {
  final bool hasCv;
  const _Steps({required this.hasCv});

  @override
  Widget build(BuildContext context) {
    Widget step(
      IconData icon,
      String title,
      String text, {
      bool done = false,
    }) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Icon(done ? Icons.check : icon)),
      title: Text(title),
      subtitle: Text(text),
    );
    return Section(
      title: 'Comment ça marche',
      icon: Icons.lightbulb_outline,
      child: Column(
        children: [
          step(
            Icons.upload_file,
            'Importez votre CV',
            'Un PDF : vos compétences sont détectées.',
            done: hasCv,
          ),
          step(Icons.link, "Ajoutez une offre", 'Collez le texte ou le lien.'),
          step(
            Icons.insights,
            'Découvrez votre score',
            'Compétences manquantes et conseils concrets.',
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color tint;
  const _Tile({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: tint),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: t.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: t.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Une seule serie : pas de legende, l'info-bulle donne l'offre et le score.
class _TrendChart extends StatelessWidget {
  final List<TrendPoint> points;
  const _TrendChart({required this.points});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = TextStyle(fontSize: 11, color: scheme.onSurfaceVariant);
    return SizedBox(
      height: 170,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: 100,
          minX: 0,
          maxX: points.length - 1,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: scheme.outlineVariant, strokeWidth: 0.6),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            bottomTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: 50,
                getTitlesWidget: (v, meta) =>
                    Text('${v.round()}', style: small),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItems: (spots) => spots.map((s) {
                final point = points[s.x.round()];
                final title = point.offerTitle.length > 28
                    ? '${point.offerTitle.substring(0, 28)}…'
                    : point.offerTitle;
                return LineTooltipItem(
                  '${point.score.round()}%\n$title',
                  TextStyle(color: scheme.onInverseSurface, fontSize: 12),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].score),
              ],
              color: scheme.primary,
              barWidth: 3,
              isCurved: true,
              preventCurveOverShooting: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: scheme.primary.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopMissing extends StatelessWidget {
  final List<MissingCount> items;
  final int offers;
  const _TopMissing({required this.items, required this.offers});

  @override
  Widget build(BuildContext context) => Column(
    children: items
        .map(
          (m) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        m.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${m.count} offre${m.count > 1 ? "s" : ""} sur $offers',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: offers == 0 ? 0 : m.count / offers,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        )
        .toList(),
  );
}

class _CvCard extends StatelessWidget {
  final AnalysisProvider provider;
  const _CvCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final has = provider.cvId != null;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Icon(
          has ? Icons.description : Icons.upload_file,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          has ? (provider.fileName ?? 'Mon CV') : 'Aucun CV importé',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          has
              ? '${provider.cvSkills.length} compétences détectées'
              : 'Commencez par importer votre CV',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => provider.goTo(1),
      ),
    );
  }
}
