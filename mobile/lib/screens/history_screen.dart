import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/history_item.dart';
import '../providers/analysis_provider.dart';
import '../theme.dart';
import '../widgets/notice_banner.dart';
import '../widgets/score_gauge.dart';
import '../widgets/soft.dart';
import 'result_screen.dart';

class HistoryTile extends StatelessWidget {
  final HistoryItem item;
  const HistoryTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: CircleAvatar(
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
      child: const Icon(Icons.check, size: 20),
    ),
    title: Text(item.offerTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      '${formatDay(item.createdAt)} · ${item.cvFilename}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: ScoreBadge(score: item.score),
    onTap: () async {
      final nav = Navigator.of(context);
      if (await context.read<AnalysisProvider>().openHistory(item)) {
        nav.push(MaterialPageRoute(builder: (_) => const ResultScreen()));
      }
    },
  );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  bool _byScore = false;

  Future<bool> _confirm(HistoryItem h) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Supprimer cette analyse ?'),
          content: Text(h.offerTitle),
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
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalysisProvider>();
    final items = p.history
        .where((h) => h.offerTitle.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    if (_byScore) items.sort((a, b) => b.score.compareTo(a.score));
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: RefreshIndicator(
        onRefresh: p.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (p.error != null)
              NoticeBanner(
                text: p.error!,
                isError: true,
                onClose: p.clearError,
              ),
            if (p.history.isEmpty)
              const EmptyState(
                title: 'Aucune analyse',
                text: 'Vos analyses apparaîtront ici.',
                badge: Icons.schedule,
              )
            else ...[
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Rechercher une offre',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Plus récentes'),
                    selected: !_byScore,
                    onSelected: (_) => setState(() => _byScore = false),
                  ),
                  ChoiceChip(
                    label: const Text('Meilleurs scores'),
                    selected: _byScore,
                    onSelected: (_) => setState(() => _byScore = true),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Glissez une carte vers la gauche pour la supprimer.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              ...items.map(
                (h) => Dismissible(
                  key: ValueKey(h.id),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => _confirm(h),
                  onDismissed: (_) => p.deleteHistoryItem(h),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24, bottom: 14),
                    child: Icon(Icons.delete, color: badColor(context)),
                  ),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: HistoryTile(item: h),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
