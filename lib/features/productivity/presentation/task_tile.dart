import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/task.dart';
import 'tasks_view.dart';

class TaskTile extends ConsumerWidget {
  const TaskTile(this.task, {super.key});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final due = task.dueDate;
    return ListTile(
      leading: Checkbox(
        value: task.done,
        semanticLabel: task.title,
        onChanged: (v) {
          final user = ref.read(authProvider).currentUser!;
          write(
            context,
            ref
                .read(tasksRepositoryProvider)
                .save(
                  user.id,
                  task.copyWith(
                    status: v! ? TaskStatus.completed : TaskStatus.pending,
                  ),
                ),
          );
        },
      ),
      title: Text(
        task.title,
        style: task.done
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(
        [
          [l.low, l.medium, l.high][task.priority.index],
          if (task.status == TaskStatus.inProgress) l.inProgress,
          if (due != null)
            MaterialLocalizations.of(context).formatMediumDate(due),
        ].join(l.localeName == 'ar' ? '، ' : ', '),
        style: task.isOverdue(DateTime.now())
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
      onTap: () => editTask(context, task),
    );
  }
}
