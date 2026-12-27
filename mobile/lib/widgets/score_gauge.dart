import 'package:flutter/material.dart';

import '../theme.dart';

class ScoreGauge extends StatelessWidget {
  final double score;
  final double size;
  final Color? color;
  final Color? trackColor;
  final String? caption; // texte sous le pourcentage
  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 160,
    this.color,
    this.trackColor,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? scoreColor(context, score);
    return Semantics(
      label: 'Score ${score.round()} pour cent',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: score / 100),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => CircularProgressIndicator(
                  value: v,
                  strokeWidth: size * 0.085,
                  strokeCap: StrokeCap.round,
                  color: c,
                  backgroundColor:
                      trackColor ??
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${score.round()}%',
                  style: TextStyle(
                    fontSize: size * 0.22,
                    fontWeight: FontWeight.w800,
                    color: color ?? Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: size * 0.075,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pastille de score pour les listes.
class ScoreBadge extends StatelessWidget {
  final double score;
  const ScoreBadge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final c = scoreColor(context, score);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${score.round()}%',
        style: TextStyle(color: c, fontWeight: FontWeight.w800),
      ),
    );
  }
}
