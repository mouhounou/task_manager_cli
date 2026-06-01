import 'dart:math';

import '../exceptions/task_exceptions.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';

enum SortField { priority, deadline, createdAt, title }

class TaskService {
  final TaskRepository _repository;

  TaskService(this._repository);


  Future<Task> addTask({
    required String title,
    required String priorityStr,
    String? deadlineStr,
    bool urgent = false,
    String escalationNote = '',
  }) async {
    final priority = PriorityExtension.fromString(priorityStr);
    DateTime? deadline;

    if (deadlineStr != null && deadlineStr.isNotEmpty) {
      try {
        deadline = DateTime.parse(deadlineStr);
      } on FormatException {
        throw InvalidTaskDataException(
          'Invalid date format "$deadlineStr". Use YYYY-MM-DD.',
        );
      }
    }

    final id = _generateId();

    final Task task = urgent
        ? UrgentTask(
      id: id,
      title: title.trim(),
      priority: priority,
      deadline: deadline,
      escalationNote: escalationNote,
    )
        : RegularTask(
      id: id,
      title: title.trim(),
      priority: priority,
      deadline: deadline,
    );

    await _repository.add(task);
    return task;
  }

  Future<List<Task>> listTasks({
    SortField sortBy = SortField.createdAt,
    bool ascending = true,
    bool? completedFilter,
  }) async {
    // ✅ .toList() crée une copie mutable de la liste non-modifiable
    var tasks = (await _repository.getAll()).toList();

    if (completedFilter != null) {
      tasks = tasks.where((t) => t.isCompleted == completedFilter).toList();
    }

    tasks.sort((a, b) {
      int cmp;
      switch (sortBy) {
        case SortField.priority:
          cmp = b.priority.weight.compareTo(a.priority.weight);
        case SortField.deadline:
          if (a.deadline == null && b.deadline == null) {
            cmp = 0;
          } else if (a.deadline == null) {
            cmp = 1;
          } else if (b.deadline == null) {
            cmp = -1;
          } else {
            cmp = a.deadline!.compareTo(b.deadline!);
          }
        case SortField.title:
          cmp = a.title.compareTo(b.title);
        case SortField.createdAt:
          cmp = a.createdAt.compareTo(b.createdAt);
      }
      return ascending ? cmp : -cmp;
    });

    return tasks;
  }

  Future<Task> completeTask(String id) async {
    final task = await _repository.getById(id);
    task.complete();
    await _repository.update(task);
    return task;
  }

  Future<void> deleteTask(String id) async {
    await _repository.delete(id);
  }

  Future<Task> getTask(String id) => _repository.getById(id);


  Future<Map<String, int>> getStats() async {
    final all = await _repository.getAll();
    return {
      'total': all.length,
      'completed': all.where((t) => t.isCompleted).length,
      'pending': all.where((t) => !t.isCompleted).length,
      'overdue': all.where((t) => t.isOverdue).length,
      'urgent': all.whereType<UrgentTask>().length,
    };
  }


  String _generateId() {
    final rand = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(8, (_) => chars[rand.nextInt(chars.length)]).join();
  }
}