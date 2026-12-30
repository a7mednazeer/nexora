import 'task.dart';

class TaskStats {
  const TaskStats({
    required this.total,
    required this.done,
    required this.overdue,
    required this.dueSoon,
  });
  final int total;
  final int done;
  final int overdue;

  /// Open tasks due today or in the following six days.
  final int dueSoon;

  int get open => total - done;
  double get completion => total == 0 ? 0 : done / total;

  factory TaskStats.of(List<Task> tasks, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 7);
    return TaskStats(
      total: tasks.length,
      done: tasks.where((t) => t.done).length,
      overdue: tasks.where((t) => t.isOverdue(now)).length,
      dueSoon: tasks
          .where(
            (t) =>
                !t.done &&
                t.dueDate != null &&
                !t.dueDate!.isBefore(today) &&
                t.dueDate!.isBefore(end),
          )
          .length,
    );
  }
}
