import '../exceptions/task_exceptions.dart';
import '../models/task.dart';

// ─── Generic Repository interface ─────────────────────────────────────────────

abstract interface class Repository<T> {
  Future<List<T>> getAll();
  Future<T> getById(String id);
  Future<void> add(T item);
  Future<void> update(T item);
  Future<void> delete(String id);
  Future<void> save();
}

// ─── In-memory Task Repository ────────────────────────────────────────────────

abstract class TaskRepository implements Repository<Task> {
  final Map<String, Task> _store = {};

  @override
  Future<List<Task>> getAll() async => List.unmodifiable(_store.values);

  @override
  Future<Task> getById(String id) async {
    final task = _store[id];
    if (task == null) throw TaskNotFoundException(id);
    return task;
  }

  @override
  Future<void> add(Task task) async {
    if (_store.containsKey(task.id)) {
      throw InvalidTaskDataException('A task with id "${task.id}" already exists.');
    }
    _store[task.id] = task;
    await save();
  }

  @override
  Future<void> update(Task task) async {
    if (!_store.containsKey(task.id)) throw TaskNotFoundException(task.id);
    _store[task.id] = task;
    await save();
  }

  @override
  Future<void> delete(String id) async {
    if (!_store.containsKey(id)) throw TaskNotFoundException(id);
    _store.remove(id);
    await save();
  }

  /// Load tasks from persistent storage into _store
  Future<void> load();

  /// Expose store for subclasses
  Map<String, Task> get store => _store;
}