import 'package:flutter_test/flutter_test.dart';

import '../lib/exceptions/task_exceptions.dart';
import '../lib/models/task.dart';
import '../lib/services/task_service.dart';
import 'in_memory_repository.dart';

void main() {
  // ─── Helpers ───────────────────────────────────────────────────────────────

  TaskService makeService() => TaskService(InMemoryTaskRepository());

  // ─── Model tests ───────────────────────────────────────────────────────────

  group('Task model', () {
    test('RegularTask is created with correct fields', () {
      final task = RegularTask(
        id: 'test01',
        title: 'Write unit tests',
        priority: Priority.high,
      );

      expect(task.id, equals('test01'));
      expect(task.title, equals('Write unit tests'));
      expect(task.priority, equals(Priority.high));
      expect(task.isCompleted, isFalse);
      expect(task.typeLabel, equals('regular'));
    });

    test('UrgentTask carries escalation note', () {
      final task = UrgentTask(
        id: 'urg01',
        title: 'Fix prod',
        priority: Priority.high,
        escalationNote: 'Server down',
      );

      expect(task.typeLabel, equals('urgent'));
      expect(task.escalationNote, equals('Server down'));
    });

    test('Task.complete() marks task as completed', () {
      final task = RegularTask(
        id: 'cmp01',
        title: 'Deploy release',
        priority: Priority.medium,
      );

      expect(task.isCompleted, isFalse);
      task.complete();
      expect(task.isCompleted, isTrue);
    });

    test('Task with empty title throws InvalidTaskDataException', () {
      expect(
            () => RegularTask(id: 'bad', title: '  ', priority: Priority.low),
        throwsA(isA<InvalidTaskDataException>()),
      );
    });

    test('Task serialises to JSON and deserialises back', () {
      final original = UrgentTask(
        id: 'ser01',
        title: 'Serialise me',
        priority: Priority.medium,
        deadline: DateTime(2025, 12, 31),
        escalationNote: 'Critical path',
      );

      final json = original.toJson();
      final restored = Task.fromJson(json);

      expect(restored, isA<UrgentTask>());
      expect(restored.id, equals(original.id));
      expect(restored.title, equals(original.title));
      expect(restored.priority, equals(original.priority));
      expect(restored.deadline?.year, equals(2025));
      expect((restored as UrgentTask).escalationNote, equals('Critical path'));
    });

    test('isOverdue returns true for past deadline on pending task', () {
      final task = RegularTask(
        id: 'ov01',
        title: 'Past due',
        priority: Priority.low,
        deadline: DateTime(2000, 1, 1),
      );

      expect(task.isOverdue, isTrue);
    });

    test('isOverdue returns false when task is completed', () {
      final task = RegularTask(
        id: 'ov02',
        title: 'Done old task',
        priority: Priority.low,
        deadline: DateTime(2000, 1, 1),
        isCompleted: true,
      );

      expect(task.isOverdue, isFalse);
    });
  });

  // ─── Priority tests ────────────────────────────────────────────────────────

  group('Priority', () {
    test('fromString parses valid values case-insensitively', () {
      expect(PriorityExtension.fromString('LOW'), equals(Priority.low));
      expect(PriorityExtension.fromString('Medium'), equals(Priority.medium));
      expect(PriorityExtension.fromString('high'), equals(Priority.high));
    });

    test('fromString throws InvalidPriorityException for unknown value', () {
      expect(
            () => PriorityExtension.fromString('critical'),
        throwsA(isA<InvalidPriorityException>()),
      );
    });

    test('Priority weights are ordered correctly', () {
      expect(Priority.high.weight, greaterThan(Priority.medium.weight));
      expect(Priority.medium.weight, greaterThan(Priority.low.weight));
    });
  });

  // ─── TaskService tests ─────────────────────────────────────────────────────

  group('TaskService', () {
    test('addTask persists and returns task', () async {
      final service = makeService();
      final task = await service.addTask(
        title: 'New task',
        priorityStr: 'medium',
      );

      expect(task.title, equals('New task'));
      expect(task.priority, equals(Priority.medium));

      final all = await service.listTasks();
      expect(all, hasLength(1));
      expect(all.first.id, equals(task.id));
    });

    test('addTask with urgent flag creates UrgentTask', () async {
      final service = makeService();
      final task = await service.addTask(
        title: 'Urgent thing',
        priorityStr: 'high',
        urgent: true,
        escalationNote: 'Escalate now',
      );

      expect(task, isA<UrgentTask>());
    });

    test('addTask with invalid date throws InvalidTaskDataException', () async {
      final service = makeService();
      expect(
            () => service.addTask(
          title: 'Bad date task',
          priorityStr: 'low',
          deadlineStr: 'not-a-date',
        ),
        throwsA(isA<InvalidTaskDataException>()),
      );
    });

    test('completeTask marks it done and persists', () async {
      final service = makeService();
      final task = await service.addTask(title: 'To complete', priorityStr: 'low');

      final updated = await service.completeTask(task.id);
      expect(updated.isCompleted, isTrue);

      final fetched = await service.getTask(task.id);
      expect(fetched.isCompleted, isTrue);
    });

    test('deleteTask removes it from the store', () async {
      final service = makeService();
      final task = await service.addTask(title: 'To delete', priorityStr: 'low');

      await service.deleteTask(task.id);
      expect(
            () => service.getTask(task.id),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('completeTask throws TaskNotFoundException for unknown id', () async {
      final service = makeService();
      expect(
            () => service.completeTask('nonexistent'),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('listTasks sorted by priority returns high first', () async {
      final service = makeService();
      await service.addTask(title: 'Low prio task', priorityStr: 'low');
      await service.addTask(title: 'High prio task', priorityStr: 'high');
      await service.addTask(title: 'Med prio task', priorityStr: 'medium');

      final sorted = await service.listTasks(sortBy: SortField.priority);
      expect(sorted[0].priority, equals(Priority.high));
      expect(sorted[1].priority, equals(Priority.medium));
      expect(sorted[2].priority, equals(Priority.low));
    });

    test('getStats returns correct counts', () async {
      final service = makeService();
      final t1 = await service.addTask(title: 'Task 1', priorityStr: 'low');
      await service.addTask(title: 'Task 2', priorityStr: 'medium');
      await service.completeTask(t1.id);

      final stats = await service.getStats();
      expect(stats['total'], equals(2));
      expect(stats['completed'], equals(1));
      expect(stats['pending'], equals(1));
    });
  });

  // ─── Exception tests ───────────────────────────────────────────────────────

  group('Custom exceptions', () {
    test('TaskNotFoundException has correct code', () {
      final ex = TaskNotFoundException('abc');
      expect(ex.code, equals('TASK_NOT_FOUND'));
      expect(ex.taskId, equals('abc'));
    });

    test('StorageException has correct code', () {
      final ex = StorageException('disk full');
      expect(ex.code, equals('STORAGE_ERROR'));
    });

    test('InvalidPriorityException includes the invalid value', () {
      final ex = InvalidPriorityException('ultra');
      expect(ex.provided, equals('ultra'));
      expect(ex.message, contains('ultra'));
    });
  });
}