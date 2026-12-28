import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Priority { low, medium, high }

enum TaskStatus { pending, inProgress, completed }

class Task {
  const Task({
    this.id = '',
    required this.title,
    this.description = '',
    this.priority = Priority.medium,
    this.status = TaskStatus.pending,
    this.dueDate,
    this.projectId,
  });

  final String id;
  final String title;
  final String description;
  final Priority priority;
  final TaskStatus status;
  final DateTime? dueDate;
  final String? projectId;

  bool get done => status == TaskStatus.completed;

  /// Overdue only once the whole due day has passed.
  bool isOverdue(DateTime now) =>
      !done &&
      dueDate != null &&
      dueDate!.isBefore(DateTime(now.year, now.month, now.day));

  Task copyWith({String? id, TaskStatus? status}) => Task(
        id: id ?? this.id,
        title: title,
        description: description,
        priority: priority,
        status: status ?? this.status,
        dueDate: dueDate,
        projectId: projectId,
      );
}

class Project {
  const Project({required this.id, required this.name});
  final String id;
  final String name;
}

abstract interface class TasksRepository {
  Stream<List<Project>> watchProjects(String userId);
  Future<void> addProject(String userId, String name);
  Future<void> deleteProject(String id);

  Stream<List<Task>> watch(String userId);

  /// Creates the task when its id is empty.
  Future<void> save(String userId, Task task);
  Future<void> delete(String id);
}

final tasksRepositoryProvider =
    Provider<TasksRepository>((ref) => throw UnimplementedError());
