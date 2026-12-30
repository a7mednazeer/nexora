import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/task.dart';
import 'task_editor.dart';
import 'task_tile.dart';
import 'planning_tabs.dart';
import 'stats_tab.dart';

final tasksProvider = StreamProvider.autoDispose<List<Task>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref.watch(tasksRepositoryProvider).watch(user.id);
});

final projectsProvider = StreamProvider.autoDispose<List<Project>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref.watch(tasksRepositoryProvider).watchProjects(user.id);
});

void editTask(BuildContext context, [Task? task]) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => TaskEditor(task: task),
);

/// Writes are not awaited: offline, Firestore completes them only after sync.
void write(BuildContext context, Future<void> operation) {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context)!.errSave;
  unawaited(
    operation.catchError((Object _) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }),
  );
}

/// Open tasks first, then by due date (undated last), then by priority.
int compareTasks(Task a, Task b) {
  if (a.done != b.done) return a.done ? 1 : -1;
  final far = DateTime(9999);
  final byDate = (a.dueDate ?? far).compareTo(b.dueDate ?? far);
  return byDate != 0 ? byDate : b.priority.index - a.priority.index;
}

class TasksView extends StatelessWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: l.list),
              Tab(text: l.calendar),
              Tab(text: l.projects),
              Tab(text: l.stats),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                TaskListTab(),
                CalendarTab(),
                ProjectsTab(),
                StatsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TaskListTab extends ConsumerWidget {
  const TaskListTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'newTask',
        tooltip: l.newTask,
        onPressed: () => editTask(context),
        child: const Icon(Icons.add),
      ),
      body: ref
          .watch(tasksProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l.errLoad)),
            data: (items) {
              if (items.isEmpty) return Center(child: Text(l.noTasks));
              final tasks = [...items]..sort(compareTasks);
              return ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  for (final t in tasks) TaskTile(t, key: ValueKey(t.id)),
                ],
              );
            },
          ),
    );
  }
}
