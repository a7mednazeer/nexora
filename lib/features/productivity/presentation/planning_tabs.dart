import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/task.dart';
import 'task_tile.dart';
import 'tasks_view.dart';

class CalendarTab extends ConsumerStatefulWidget {
  const CalendarTab({super.key});
  @override
  ConsumerState<CalendarTab> createState() => _CalendarState();
}

class _CalendarState extends ConsumerState<CalendarTab> {
  DateTime _day = DateUtils.dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final due = [
      for (final t in ref.watch(tasksProvider).value ?? const <Task>[])
        if (t.dueDate != null && DateUtils.isSameDay(t.dueDate, _day)) t,
    ]..sort(compareTasks);
    return ListView(
      children: [
        CalendarDatePicker(
          initialDate: _day,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          onDateChanged: (d) => setState(() => _day = d),
        ),
        if (due.isEmpty) Center(child: Text(l.dayEmpty)),
        for (final t in due) TaskTile(t, key: ValueKey(t.id)),
      ],
    );
  }
}

class ProjectsTab extends ConsumerWidget {
  const ProjectsTab({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    var name = '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.newProject),
        content: TextField(
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(labelText: l.projectName),
          onChanged: (v) => name = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, name.trim()),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty || !context.mounted) return;
    final user = ref.read(authProvider).currentUser!;
    write(
      context,
      ref.read(tasksRepositoryProvider).addProject(user.id, result),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Project project,
  ) async {
    final l = AppLocalizations.of(context)!;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(l.deleteProject),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    write(context, ref.read(tasksRepositoryProvider).deleteProject(project.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'newProject',
        tooltip: l.newProject,
        onPressed: () => _add(context, ref),
        child: const Icon(Icons.create_new_folder_outlined),
      ),
      body: projects.isEmpty
          ? Center(child: Text(l.noProjects))
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (final p in projects)
                  _tile(
                    context,
                    ref,
                    p,
                    tasks.where((t) => t.projectId == p.id).toList(),
                  ),
              ],
            ),
    );
  }

  Widget _tile(
    BuildContext context,
    WidgetRef ref,
    Project p,
    List<Task> items,
  ) {
    final done = items.where((t) => t.done).length;
    items.sort(compareTasks);
    return ExpansionTile(
      key: ValueKey(p.id),
      leading: IconButton(
        tooltip: AppLocalizations.of(context)!.delete,
        icon: const Icon(Icons.delete_outline),
        onPressed: () => _delete(context, ref, p),
      ),
      title: Text('${p.name} ($done/${items.length})'),
      subtitle: LinearProgressIndicator(
        value: items.isEmpty ? 0 : done / items.length,
      ),
      children: [for (final t in items) TaskTile(t, key: ValueKey(t.id))],
    );
  }
}
