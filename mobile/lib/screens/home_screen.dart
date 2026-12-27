import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/cv_skill.dart';
import '../providers/analysis_provider.dart';
import '../widgets/illustration.dart';
import '../widgets/notice_banner.dart';
import '../widgets/section.dart';
import 'result_screen.dart';

/// Onglet "Analyser" : le CV, puis l'offre, puis un gros bouton en bas.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Affichage seul : montrer le champ de l'offre avant l'import du CV.
  bool _manual = false;

  Future<String?> _ask(
    BuildContext context, {
    required String title,
    required String hint,
    required String action,
    String? help,
    TextInputType? keyboard,
  }) async {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              autofocus: true,
              keyboardType: keyboard,
              onChanged: (v) => value = v,
              onSubmitted: (v) => Navigator.pop(ctx, v),
              decoration: InputDecoration(hintText: hint),
            ),
            if (help != null) ...[
              const SizedBox(height: 10),
              Text(help, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, value),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<void> _askUrl(BuildContext context, AnalysisProvider p) async {
    final url = await _ask(
      context,
      title: 'Offre depuis un lien',
      hint: 'https://...',
      action: 'Importer',
      keyboard: TextInputType.url,
      help:
          "LinkedIn, Indeed, site d'entreprise... Si le site demande une "
          "connexion, copiez le texte de l'offre et collez-le.",
    );
    if (url != null && url.trim().isNotEmpty) await p.importOfferFromUrl(url);
  }

  Future<void> _askSkill(BuildContext context, AnalysisProvider p) async {
    final name = await _ask(
      context,
      title: 'Ajouter une compétence',
      hint: 'ex : docker',
      action: 'Ajouter',
    );
    if (name != null) await p.addSkill(name);
  }

  /// La preuve : la phrase du CV qui justifie la competence.
  void _showSkill(BuildContext context, CvSkill s) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.name, style: Theme.of(ctx).textTheme.headlineSmall),
            Text('Niveau estimé : ${s.level}'),
            const SizedBox(height: 12),
            Text(
              s.evidence == null
                  ? 'Ajoutée par vous.'
                  : 'Trouvée dans votre CV :\n« ${s.evidence} »',
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _paste(AnalysisProvider p) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) p.offerController.text = data!.text!;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final welcome = p.cvId == null;
    final showOffer = !welcome || _manual || p.offerController.text.isNotEmpty;
    final title = Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontWeight: FontWeight.w800);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: "Retour à l'accueil",
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => p.goTo(0),
        ),
        title: const Text('Analyser un CV'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (p.error != null)
                  NoticeBanner(
                    text: p.error!,
                    isError: true,
                    onClose: p.clearError,
                  ),
                if (welcome) ..._welcome(p, title, showOffer),
                if (!welcome) _cvSection(context, p),
                if (showOffer) _offerSection(context, p),
                const _Tip(),
              ],
            ),
          ),
          if (showOffer) _analyzeBar(context, p),
        ],
      ),
    );
  }

  List<Widget> _welcome(AnalysisProvider p, TextStyle? title, bool showOffer) =>
      [
        const Center(child: CvIllustration(size: 170)),
        const SizedBox(height: 8),
        Text('Importez votre CV', textAlign: TextAlign.center, style: title),
        const SizedBox(height: 6),
        const Text(
          'Téléchargez votre CV en PDF pour obtenir votre score de '
          'compatibilité.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: p.loading ? null : p.pickCv,
          icon: const Icon(Icons.cloud_upload),
          label: const Text('Choisir un fichier'),
        ),
        if (!showOffer) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('ou'),
                ),
                Expanded(child: Divider()),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _manual = true),
            icon: const Icon(Icons.edit),
            label: const Text('Saisir une offre manuellement'),
          ),
        ],
        const SizedBox(height: 18),
      ];

  Widget _cvSection(BuildContext context, AnalysisProvider p) => Section(
    title: '1. Mon CV',
    icon: Icons.description_outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: p.loading ? null : p.pickCv,
            icon: const Icon(Icons.upload_file),
            label: Text(
              p.fileName ?? 'Importer mon CV (PDF)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (p.cvDegraded)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: NoticeBanner(
              text:
                  "Mode dégradé : l'IA est indisponible, seules "
                  'les compétences connues ont été détectées.',
            ),
          ),
        const SizedBox(height: 14),
        Text(
          '${p.cvSkills.length} compétences · touchez pour voir la preuve',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          children: [
            ...p.cvSkills.map(
              (s) => InputChip(
                label: Text(s.name),
                onPressed: () => _showSkill(context, s),
                onDeleted: p.loading ? null : () => p.removeSkill(s.name),
              ),
            ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Ajouter'),
              onPressed: p.loading ? null : () => _askSkill(context, p),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _offerSection(BuildContext context, AnalysisProvider p) => Section(
    title: "2. L'offre d'emploi",
    icon: Icons.work_outline,
    trailing: IconButton(
      tooltip: "Effacer l'offre",
      icon: const Icon(Icons.backspace_outlined),
      onPressed: p.offerController.clear,
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: p.loading ? null : () => _paste(p),
                icon: const Icon(Icons.content_paste),
                label: const Text('Coller'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: p.loading ? null : () => _askUrl(context, p),
                icon: const Icon(Icons.link),
                label: const Text('Depuis un lien'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: p.offerController,
          minLines: 6,
          maxLines: 10,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            hintText: "Collez ici le texte de l'offre d'emploi",
          ),
        ),
      ],
    ),
  );

  Widget _analyzeBar(BuildContext context, AnalysisProvider p) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: Column(
      children: [
        if (p.cvId == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              "Importez d'abord votre CV pour lancer l'analyse.",
              textAlign: TextAlign.center,
            ),
          ),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Analyser la correspondance'),
            onPressed: (p.loading || p.cvId == null)
                ? null
                : () async {
                    FocusScope.of(context).unfocus();
                    final nav = Navigator.of(context);
                    if (await p.analyze()) {
                      nav.push(
                        MaterialPageRoute(builder: (_) => const ResultScreen()),
                      );
                    }
                  },
          ),
        ),
      ],
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Row(
      children: [
        Icon(Icons.lightbulb, color: Color(0xFFF59E0B)),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            "Astuce : plus l'offre est précise, plus l'analyse sera "
            'pertinente !',
          ),
        ),
      ],
    ),
  );
}
