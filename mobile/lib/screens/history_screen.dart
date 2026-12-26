import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/analysis_provider.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/notice_banner.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    // apres le premier affichage, pour ne pas notifier pendant la construction
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AnalysisProvider>().loadHistory();
    });
  }

  Color _color(double s) => s >= 75
      ? const Color(0xFF1B998B)
      : s >= 50
          ? const Color(0xFFF28F3B)
          : const Color(0xFFD1495B);

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: SafeArea(
        child: LoadingOverlay(
          loading: p.loading,
          label: p.loadingLabel,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (p.error != null)
              NoticeBanner(text: p.error!, isError: true, onClose: p.clearError),
            if (p.history.isEmpty && !p.loading && p.error == null)
              const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Aucune analyse pour le moment.',
                      textAlign: TextAlign.center)),
            ...p.history.map((h) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: _color(h.score),
                        child: Text('${h.score.round()}',
                            style: const TextStyle(color: Colors.white))),
                    title: Text(h.offerTitle,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${h.day} - ${h.cvFilename}',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      tooltip: 'Supprimer',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => p.deleteHistoryItem(h),
                    ),
                    onTap: () async {
                      final nav = Navigator.of(context);
                      if (await p.openHistory(h)) {
                        nav.push(MaterialPageRoute(
                            builder: (_) => const ResultScreen()));
                      }
                    },
                  ),
                )),
          ]),
        ),
      ),
    );
  }
}
