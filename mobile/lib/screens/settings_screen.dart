import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/analysis_provider.dart';
import '../theme.dart';
import '../widgets/section.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _url;
  String? _status;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController();
  }

  /// L'adresse enregistree est chargee apres la creation de l'ecran.
  String? _shownUrl;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final api = context.read<AnalysisProvider>().api;
    setState(() => _status = 'Test en cours...');
    await api.setBaseUrl(_url.text);
    final ok = await api.ping();
    if (ok && mounted) await context.read<AnalysisProvider>().refresh();
    if (!mounted) return;
    setState(() => _status = ok ? 'Connexion réussie' : 'Serveur injoignable');
  }

  Future<void> _delete() async {
    final p = context.read<AnalysisProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer mes données ?'),
        content: const Text(
          'Votre CV, vos compétences et tout votre historique seront '
          'définitivement supprimés du serveur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final done = await p.deleteMyData();
    messenger.showSnackBar(
      SnackBar(
        content: Text(done ? 'Données supprimées' : (p.error ?? 'Échec')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    if (_shownUrl != p.api.baseUrl) {
      _shownUrl = p.api.baseUrl;
      _url.text = p.api.baseUrl;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              gradient: brandGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: brandStart, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mon espace',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        p.cvId == null
                            ? 'Aucun CV importé'
                            : '${p.cvSkills.length} compétences · '
                                  '${p.stats.offers} offre(s) analysée(s)',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Section(
            title: 'Apparence',
            icon: Icons.palette_outlined,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
                ButtonSegment(value: ThemeMode.light, label: Text('Clair')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Sombre')),
              ],
              selected: {p.themeMode},
              onSelectionChanged: (v) => p.setThemeMode(v.first),
            ),
          ),
          Section(
            title: 'Adresse du serveur',
            icon: Icons.dns_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Émulateur Android : http://10.0.2.2:8000\n'
                  'Téléphone réel : http://IP-DU-PC:8000 (même Wi-Fi)',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 10),
                TextField(controller: _url, keyboardType: TextInputType.url),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _test,
                  child: const Text('Enregistrer et tester'),
                ),
                if (_status != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(_status!),
                  ),
              ],
            ),
          ),
          Section(
            title: 'Confidentialité',
            icon: Icons.lock_outline,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Vos e-mails, téléphones et liens de profil sont retirés avant '
                  "stockage et avant tout envoi à l'IA.",
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _delete,
                  icon: Icon(Icons.delete_forever, color: badColor(context)),
                  label: const Text('Supprimer mes données'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
