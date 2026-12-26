import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/analysis_provider.dart';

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
    _url = TextEditingController(text: context.read<AnalysisProvider>().api.baseUrl);
  }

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
    if (!mounted) return;
    setState(() => _status = ok ? 'Connexion reussie' : 'Serveur injoignable');
  }

  Future<void> _delete() async {
    final p = context.read<AnalysisProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer mes donnees ?'),
        content: const Text(
            'Votre CV, vos competences et tout votre historique seront '
            'definitivement supprimes du serveur.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    final done = await p.deleteMyData();
    messenger.showSnackBar(SnackBar(
        content: Text(done ? 'Donnees supprimees' : (p.error ?? 'Echec'))));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Reglages')),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('Adresse du serveur',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
                'Emulateur Android : http://10.0.2.2:8000\n'
                "Telephone reel : http://IP-DU-PC:8000 (meme Wi-Fi)",
                style: TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            FilledButton(
                onPressed: _test, child: const Text('Enregistrer et tester')),
            if (_status != null)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(_status!)),
            const Divider(height: 40),
            Text('Confidentialite',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
                'Vos emails, telephones et liens de profil sont retires avant '
                "stockage et avant tout envoi a l'IA."),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _delete,
              icon: const Icon(Icons.delete_forever, color: Color(0xFFD1495B)),
              label: const Text('Supprimer mes donnees'),
            ),
          ]),
        ),
      );
}
