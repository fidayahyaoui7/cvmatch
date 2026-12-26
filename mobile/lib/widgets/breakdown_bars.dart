import 'package:flutter/material.dart';

class BreakdownBars extends StatelessWidget {
  final Map<String, dynamic> breakdown;
  const BreakdownBars({super.key, required this.breakdown});

  @override
  Widget build(BuildContext context) => Column(
        children: breakdown.entries.map((e) {
          final v = (e.value as num).toDouble();
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 120, child: Text(e.key, maxLines: 2, overflow: TextOverflow.ellipsis)),
              Expanded(
                child: LinearProgressIndicator(
                    value: v / 100, minHeight: 10,
                    borderRadius: BorderRadius.circular(5)),
              ),
              SizedBox(width: 44, child: Text('  ${v.round()}%')),
            ]),
          );
        }).toList(),
      );
}
