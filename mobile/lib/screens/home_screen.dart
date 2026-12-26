import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/analysis_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('CVMatch')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        OutlinedButton.icon(
          onPressed: p.loading ? null : p.pickCv,
          icon: const Icon(Icons.upload_file),
          label: Text(p.fileName ?? 'Importer mon CV (PDF)'),
        ),
        const SizedBox(height: 12),
        if (p.loading) const Center(child: CircularProgressIndicator()),
        Wrap(
            spacing: 6,
            children: p.cvSkills.map((s) => Chip(label: Text(s))).toList()),
        if (p.error != null)
          Text(p.error!, style: const TextStyle(color: Colors.red)),
      ]),
    );
  }
}