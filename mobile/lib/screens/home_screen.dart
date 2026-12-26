import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/analysis_provider.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _offer = TextEditingController();

  @override
  void dispose() {
    _offer.dispose();
    super.dispose();
  }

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
        Wrap(
            spacing: 6,
            children: p.cvSkills.map((s) => Chip(label: Text(s))).toList()),
        const SizedBox(height: 12),
        TextField(
          controller: _offer,
          maxLines: 8,
          decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: "Collez ici le texte de l'offre d'emploi"),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: (p.loading || p.cvId == null)
              ? null
              : () async {
                  await p.analyze(_offer.text);
                  if (p.result != null && context.mounted) {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ResultScreen()));
                  }
                },
          child: p.loading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('ANALYSER'),
        ),
        if (p.error != null)
          Text(p.error!, style: const TextStyle(color: Colors.red)),
      ]),
    );
  }
}