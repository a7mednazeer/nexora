import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/task.dart';

class FirestoreTasks implements TasksRepository {
  CollectionReference<Map<String, dynamic>> get _tasks =>
      FirebaseFirestore.instance.collection('tasks');

  CollectionReference<Map<String, dynamic>> get _projects =>
      FirebaseFirestore.instance.collection('projects');

  @override
  Stream<List<Project>> watchProjects(String userId) => _projects
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((snap) => [
            for (final doc in snap.docs)
              Project(id: doc.id, name: doc.data()['name'] as String? ?? ''),
          ]);

  @override
  Future<void> addProject(String userId, String name) async {
    await _projects.add({
      'userId': userId,
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteProject(String id) => _projects.doc(id).delete();

  @override
  Stream<List<Task>> watch(String userId) =>
      _tasks.where('userId', isEqualTo: userId).snapshots().map((snap) => [
            for (final doc in snap.docs) _read(doc.id, doc.data()),
          ]);

  Task _read(String id, Map<String, dynamic> d) => Task(
        id: id,
        title: d['title'] as String? ?? '',
        description: d['description'] as String? ?? '',
        priority:
            Priority.values.asNameMap()[d['priority']] ?? Priority.medium,
        status:
            TaskStatus.values.asNameMap()[d['status']] ?? TaskStatus.pending,
        dueDate: (d['dueDate'] as Timestamp?)?.toDate(),
        projectId: d['projectId'] as String?,
      );

  @override
  Future<void> save(String userId, Task task) async {
    final data = <String, dynamic>{
      'userId': userId,
      'title': task.title,
      'description': task.description,
      'priority': task.priority.name,
      'status': task.status.name,
      'dueDate':
          task.dueDate == null ? null : Timestamp.fromDate(task.dueDate!),
      'projectId': task.projectId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (task.id.isEmpty) {
      await _tasks.add({...data, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await _tasks.doc(task.id).update(data);
    }
  }

  @override
  Future<void> delete(String id) => _tasks.doc(id).delete();
}
