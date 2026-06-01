import '../lib/repositories/task_repository.dart';


class InMemoryTaskRepository extends TaskRepository {
  @override
  Future<void> load() async {} // no-op

  @override
  Future<void> save() async {} // no-op
}