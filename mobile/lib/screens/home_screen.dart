import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/analysis_provider.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/notice_banner.dart';
import 'history_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _askUrl(BuildContext context, AnalysisProvider p) async {
    final c = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Offre depuis un lien"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: c,
            keyboardType: TextInputType.url,
            autofocus: true,
            decoration: const InputDecoration(
                hintText: 'https://www.linkedin.com/jobs/view/...'),
          ),
          const SizedBox(height: 8),
          const Text(
              "LinkedIn, Indeed, site d'entreprise... Si le site demande une "
              "connexion, copiez le texte de l'offre et collez-le.",
              style: TextStyle(fontSize: 12)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Importer')),
        ],
      ),
    );
    c.dispose();
    if (url != null && url.trim().isNotEmpty) {
      await p.importOfferFromUrl(url);
    }
  }

  Future<void> _askSkill(BuildContext context, AnalysisProvider p) async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter une competence'),
        content: TextField(
            controller: c,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'ex : docker')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Ajouter')),
        ],
      ),
    );
    c.dispose();
    if (name != null) await p.addSkill(name);
  }

  Future<void> _paste(AnalysisProvider p) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) p.offerController.text = data!.text!;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('CVMatch'), actions: [
        IconButton(
          tooltip: 'Historique',
          icon: const Icon(Icons.history),
          onPressed: p.loading
              ? null
              : () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen())),
        ),
        IconButton(
          tooltip: 'Reglages',
          icon: const Icon(Icons.settings),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
      ]),
      body: SafeArea(
        child: LoadingOverlay(
          loading: p.loading,
          label: p.loadingLabel,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (p.error != null)
              NoticeBanner(text: p.error!, isError: true, onClose: p.clearError),
            // ---- 1. CV ----
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('1. Mon CV', style: t.titleMedium),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: p.loading ? null : p.pickCv,
                        icon: const Icon(Icons.upload_file),
                        label: Text(p.fileName ?? 'Importer mon CV (PDF)',
                            overflow: TextOverflow.ellipsis),
                      ),
                      if (p.cvDegraded)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              "Mode degrade : l'IA est indisponible, seules les competences "
                              'connues ont ete detectees.',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFFB36200))),
                        ),
                      if (p.cvId != null) ...[
                        const SizedBox(height: 12),
                        Text('Competences detectees (touchez x pour retirer)',
                            style: t.bodySmall),
                        const SizedBox(height: 4),
                        Wrap(spacing: 6, runSpacing: 0, children: [
                          ...p.cvSkills.map((s) => Tooltip(
                                message: s.evidence ?? s.level,
                                child: InputChip(
                                  label: Text(s.name),
                                  onDeleted: p.loading
                                      ? null
                                      : () => p.removeSkill(s.name),
                                ),
                              )),
                          ActionChip(
                            avatar: const Icon(Icons.add, size: 16),
                            label: const Text('Ajouter'),
                            onPressed:
                                p.loading ? null : () => _askSkill(context, p),
                          ),
                        ]),
                      ],
                    ]),
              ),
            ),
            // ---- 2. Offre ----
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("2. L'offre d'emploi", style: t.titleMedium),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: p.loading ? null : () => _paste(p),
                            icon: const Icon(Icons.content_paste),
                            label: const Text('Coller'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                p.loading ? null : () => _askUrl(context, p),
                            icon: const Icon(Icons.link),
                            label: const Text('Depuis un lien'),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      TextField(
                        controller: p.offerController,
                        maxLines: 8,
                        textInputAction: TextInputAction.newline,
                        decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: "Collez ici le texte de l'offre d'emploi"),
                      ),
                    ]),
              ),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.analytics),
              onPressed: (p.loading || p.cvId == null)
                  ? null
                  : () async {
                      FocusScope.of(context).unfocus();
                      final nav = Navigator.of(context);
                      final ok = await p.analyze();
                      if (ok) {
                        nav.push(MaterialPageRoute(
                            builder: (_) => const ResultScreen()));
                      }
                    },
              label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('ANALYSER')),
            ),
            if (p.cvId == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text("Importez d'abord votre CV pour lancer l'analyse.",
                    textAlign: TextAlign.center),
              ),
          ]),
        ),
      ),
    );
  }
}
