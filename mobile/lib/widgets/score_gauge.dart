import 'package:flutter/material.dart';

class ScoreGauge extends StatelessWidget {
  final double score;
  const ScoreGauge({super.key, required this.score});

  Color get _color => score >= 75
      ? const Color(0xFF1B998B)
      : score >= 50
          ? const Color(0xFFF28F3B)
          : const Color(0xFFD1495B);

  String get _label => score >= 75
      ? 'Excellente correspondance'
      : score >= 50
          ? 'Bonne base, a renforcer'
          : 'Ecart important';

  @override
  Widget build(BuildContext context) => Column(children: [
        Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: 160,
            height: 160,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: score / 100),
              duration: const Duration(milliseconds: 900),
              builder: (_, v, __) => CircularProgressIndicator(
                  value: v,
                  strokeWidth: 12,
                  color: _color,
                  backgroundColor: Colors.grey.shade200),
            ),
          ),
          Text('${score.round()}%',
              style: TextStyle(
                  fontSize: 38, fontWeight: FontWeight.bold, color: _color)),
        ]),
        const SizedBox(height: 8),
        Text(_label, style: Theme.of(context).textTheme.titleMedium),
      ]);
}