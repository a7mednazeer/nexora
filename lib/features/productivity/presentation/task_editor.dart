import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/task.dart';
import 'tasks_view.dart';

class TaskEditor extends ConsumerStatefulWidget {
  const TaskEditor({super.key, this.task});
  final Task? task;
  @override
  ConsumerState<TaskEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late final _description = TextEditingController(
    text: widget.task?.description,
  );
  late Priority _priority = widget.task?.priority ?? Priority.medium;
  late TaskStatus _status = widget.task?.status ?? TaskStatus.pending;
  late DateTime? _due = widget.task?.dueDate;
  late String? _project = widget.task?.projectId;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(authProvider).currentUser!;
    write(
      context,
      ref
          .read(tasksRepositoryProvider)
          .save(
            user.id,
            Task(
              id: widget.task?.id ?? '',
              title: _title.text.trim(),
              description: _description.text.trim(),
              priority: _priority,
              status: _status,
              dueDate: _due,
              projectId: _project,
            ),
          ),
    );
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context)!;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(l.deleteAsk),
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
    if (yes != true || !mounted) return;
    write(context, ref.read(tasksRepositoryProvider).delete(widget.task!.id));
    Navigator.pop(context);
  }

  Widget _choice<T>(
    List<T> values,
    List<String> labels,
    T value,
    ValueChanged<T> set,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (var i = 0; i < values.length; i++)
          ButtonSegment(value: values[i], label: Text(labels[i])),
      ],
      selected: {value},
      onSelectionChanged: (s) => setState(() => set(s.first)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          children: [
            Text(
              widget.task == null ? l.newTask : l.editTask,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextFormField(
              controller: _title,
              maxLength: 200,
              decoration: InputDecoration(labelText: l.title),
              validator: (v) => (v ?? '').trim().isEmpty ? l.errTitle : null,
            ),
            TextFormField(
              controller: _description,
              maxLength: 2000,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: l.description),
            ),
            Text(l.priority),
            _choice(
              Priority.values,
              [l.low, l.medium, l.high],
              _priority,
              (v) => _priority = v,
            ),
            Text(l.status),
            _choice(
              TaskStatus.values,
              [l.pending, l.inProgress, l.completed],
              _status,
              (v) => _status = v,
            ),
            if (projects.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  for (final (id, name) in <(String?, String)>[
                    (null, l.noProject),
                    for (final p in projects) (p.id, p.name),
                  ])
                    ChoiceChip(
                      label: Text(name),
                      selected: _project == id,
                      onSelected: (_) => setState(() => _project = id),
                    ),
                ],
              ),
            TextButton.icon(
              icon: const Icon(Icons.event),
              label: Text(
                _due == null
                    ? l.dueDate
                    : MaterialLocalizations.of(context).formatMediumDate(_due!),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _due ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null && mounted) setState(() => _due = picked);
              },
            ),
            FilledButton(onPressed: _save, child: Text(l.save)),
            if (widget.task != null)
              TextButton(onPressed: _delete, child: Text(l.delete)),
          ],
        ),
      ),
    );
  }
}
