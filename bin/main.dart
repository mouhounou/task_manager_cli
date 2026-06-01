import 'dart:io';
import 'package:learn/repositories/json_file_task_repository.dart';
import 'package:learn/services/cli_handler.dart';
import 'package:learn/services/task_service.dart';

Future<void> main(List<String> arguments) async {
  final filePath = Platform.environment['TASK_FILE'] ?? 'tasks.json';
  final repository = JsonFileTaskRepository(filePath: filePath);
  await repository.load();
  final service = TaskService(repository);
  final cli = CliHandler(service);
  await cli.run(arguments);
}