import 'package:flutter/material.dart';

import '../theme.dart';

class BreakdownBars extends StatelessWidget {
  final Map<String, dynamic> breakdown;
  const BreakdownBars({super.key, required this.breakdown});

  @override
  Widget build(BuildContext context) => Column(
    children: breakdown.entries.map((e) {
      final v = (e.value as num).toDouble();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(capitalize(e.key))),
                Text(
                  '${v.round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: v / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }).toList(),
  );
}
