import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/task.dart';
import 'task_editor.dart';

final tasksProvider = StreamProvider.autoDispose<List<Task>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref.watch(tasksRepositoryProvider).watch(user.id);
});

/// Writes are not awaited: offline, Firestore completes them only after sync.
void write(BuildContext context, Future<void> operation) {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context)!.errSave;
  unawaited(operation.catchError((Object _) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }));
}

/// Open tasks first, then by due date (undated last), then by priority.
int compareTasks(Task a, Task b) {
  if (a.done != b.done) return a.done ? 1 : -1;
  final far = DateTime(9999);
  final byDate = (a.dueDate ?? far).compareTo(b.dueDate ?? far);
  return byDate != 0 ? byDate : b.priority.index - a.priority.index;
}

class TasksView extends ConsumerWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;

    void edit([Task? task]) => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => TaskEditor(task: task),
        );

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: l.newTask,
        onPressed: edit,
        child: const Icon(Icons.add),
      ),
      body: ref.watch(tasksProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l.errLoad)),
            data: (items) {
              if (items.isEmpty) return Center(child: Text(l.noTasks));
              final tasks = [...items]..sort(compareTasks);
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: tasks.length,
                itemBuilder: (context, i) {
                  final t = tasks[i];
                  final priority =
                      [l.low, l.medium, l.high][t.priority.index];
                  return ListTile(
                    key: ValueKey(t.id),
                    leading: Checkbox(
                      value: t.done,
                      semanticLabel: t.title,
                      onChanged: (v) {
                        final user = ref.read(authProvider).currentUser!;
                        write(
                          context,
                          ref.read(tasksRepositoryProvider).save(
                              user.id,
                              t.copyWith(
                                  status: v!
                                      ? TaskStatus.completed
                                      : TaskStatus.pending)),
                        );
                      },
                    ),
                    title: Text(t.title,
                        style: t.done
                            ? const TextStyle(
                                decoration: TextDecoration.lineThrough)
                            : null),
                    subtitle: Text(
                      [
                        priority,
                        if (t.status == TaskStatus.inProgress) l.inProgress,
                        if (t.dueDate != null)
                          dates.formatMediumDate(t.dueDate!),
                      ].join(l.localeName == 'ar' ? '، ' : ', '),
                      style: t.isOverdue(DateTime.now())
                          ? TextStyle(color: error)
                          : null,
                    ),
                    onTap: () => edit(t),
                  );
                },
              );
            },
          ),
    );
  }
}
