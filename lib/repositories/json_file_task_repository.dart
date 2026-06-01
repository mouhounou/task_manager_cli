import 'dart:convert';
import 'dart:io';

import '../exceptions/task_exceptions.dart';
import '../models/task.dart';
import 'task_repository.dart';

class JsonFileTaskRepository extends TaskRepository {
  final String filePath;

  JsonFileTaskRepository({required this.filePath});

  @override
  Future<void> load() async {
    final file = File(filePath);
    if (!await file.exists()) return;

    try {
      final content = await file.readAsString();
      if (content.trim().isEmpty) return;

      final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
      store.clear();
      for (final item in jsonList) {
        final task = Task.fromJson(item as Map<String, dynamic>);
        store[task.id] = task;
      }
    } on FormatException catch (e) {
      throw StorageException('Failed to parse tasks file: ${e.message}');
    } on FileSystemException catch (e) {
      throw StorageException('Failed to read tasks file: ${e.message}');
    }
  }

  @override
  Future<void> save() async {
    try {
      final file = File(filePath);
      final parent = file.parent;
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      final tasks = store.values.map((t) => t.toJson()).toList();
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(tasks),
      );
    } on FileSystemException catch (e) {
      throw StorageException('Failed to write tasks file: ${e.message}');
    }
  }
}