import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/task_stats.dart';
import 'tasks_view.dart';

class StatsTab extends ConsumerWidget {
  const StatsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return ref
        .watch(tasksProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(child: Text(l.errLoad)),
          data: (tasks) {
            final s = TaskStats.of(tasks, DateTime.now());
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                LinearProgressIndicator(value: s.completion, minHeight: 8),
                const SizedBox(height: 12),
                for (final (label, value) in [
                  (l.completed, '${s.done} / ${s.total}'),
                  (l.openTasks, '${s.open}'),
                  (l.overdue, '${s.overdue}'),
                  (l.dueSoon, '${s.dueSoon}'),
                ])
                  ListTile(title: Text(label), trailing: Text(value)),
              ],
            );
          },
        );
  }
}
