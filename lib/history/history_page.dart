import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../result/result_page.dart';
import '../widgets/content_summary.dart';
import '../widgets/mascot.dart';
import 'history.dart';
import 'history_page.i18n.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('History'.i18n),
        actions: [
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Delete all'.i18n,
                icon: const Icon(Icons.delete_sweep_rounded),
                onPressed: () => _clear(context, ref),
              ),
            ),
        ],
      ),
      body: entries.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  const Mascot(mood: MascotMood.sleepy, size: 140),
                  Text(
                    'No codes yet'.i18n,
                    style: const TextStyle(fontSize: 21),
                  ),
                ],
              ),
            )
          : SafeArea(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _EntryTile(entries[i]),
              ),
            ),
    );
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete the whole history?'.i18n),
        actionsOverflowButtonSpacing: 12,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete'.i18n),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Keep'.i18n),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await ref.read(historyProvider.notifier).clear();
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile(this.entry);

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icon, title) = contentSummary(entry.text);
    final material = MaterialLocalizations.of(context);
    final time = TimeOfDay.fromDateTime(entry.time);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => ResultPage(entry.text)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
          child: Row(
            children: [
              Icon(icon, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${material.formatShortDate(entry.time)}, '
                      '${material.formatTimeOfDay(time, alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete'.i18n,
                icon: const Icon(Icons.close_rounded),
                onPressed: () =>
                    ref.read(historyProvider.notifier).remove(entry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
