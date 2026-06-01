import 'dart:io';

import '../exceptions/task_exceptions.dart';
import '../services/task_service.dart';

class CliHandler {
  final TaskService _service;

  CliHandler(this._service);

  Future<void> run(List<String> args) async {
    if (args.isEmpty) {
      _printHelp();
      return;
    }

    final command = args[0].toLowerCase();

    try {
      switch (command) {
        case 'add':
          await _handleAdd(args.sublist(1));
        case 'list':
          await _handleList(args.sublist(1));
        case 'complete':
          await _handleComplete(args.sublist(1));
        case 'delete':
          await _handleDelete(args.sublist(1));
        case 'show':
          await _handleShow(args.sublist(1));
        case 'stats':
          await _handleStats();
        case 'help':
          _printHelp();
        default:
          stderr.writeln('Unknown command: "$command". Run "help" for usage.');
          exitCode = 1;
      }
    } on TaskManagerException catch (e) {
      stderr.writeln('\n  Error: ${e.message}');
      exitCode = 1;
    } catch (e) {
      stderr.writeln('\n  Unexpected error: $e');
      exitCode = 1;
    }
  }


  Future<void> _handleAdd(List<String> args) async {
    final params = _parseFlags(args);

    final title = params['title'] ?? params['t'];
    final priority = params['priority'] ?? params['p'] ?? 'medium';
    final deadline = params['deadline'] ?? params['d'];
    final urgent = params.containsKey('urgent') || params.containsKey('u');
    final note = params['note'] ?? params['n'] ?? '';

    if (title == null || title.isEmpty) {
      throw InvalidTaskDataException(
        'Title is required. Use --title "My task"',
      );
    }

    final task = await _service.addTask(
      title: title,
      priorityStr: priority,
      deadlineStr: deadline,
      urgent: urgent,
      escalationNote: note,
    );

    stdout.writeln('\n  Task added successfully!');
    stdout.writeln(task.toDisplay());
  }

  Future<void> _handleList(List<String> args) async {
    final params = _parseFlags(args);

    final sortStr = params['sort'] ?? params['s'] ?? 'createdAt';
    final showAll = !(params.containsKey('pending') || params.containsKey('done'));
    final pendingOnly = params.containsKey('pending');

    SortField sort;
    switch (sortStr) {
      case 'priority':
        sort = SortField.priority;
      case 'deadline':
        sort = SortField.deadline;
      case 'title':
        sort = SortField.title;
      default:
        sort = SortField.createdAt;
    }

    bool? filter;
    if (!showAll) filter = !pendingOnly;

    final tasks = await _service.listTasks(sortBy: sort, completedFilter: filter);

    if (tasks.isEmpty) {
      stdout.writeln('\n  No tasks found.');
      return;
    }

    stdout.writeln('\n  Tasks (sorted by $sortStr) — ${tasks.length} item(s)\n');
    for (final task in tasks) {
      stdout.writeln('  ${task.toShortDisplay()}  [${task.id}]');
    }
    stdout.writeln('');
  }


  Future<void> _handleComplete(List<String> args) async {
    if (args.isEmpty) {
      throw InvalidTaskDataException('Provide a task ID. Usage: complete <id>');
    }
    final task = await _service.completeTask(args[0]);
    stdout.writeln('\n Task marked as completed!');
    stdout.writeln('   ${task.toShortDisplay()}');
  }


  Future<void> _handleDelete(List<String> args) async {
    if (args.isEmpty) {
      throw InvalidTaskDataException('Provide a task ID. Usage: delete <id>');
    }
    await _service.deleteTask(args[0]);
    stdout.writeln('\n   Task "${args[0]}" deleted.');
  }


  Future<void> _handleShow(List<String> args) async {
    if (args.isEmpty) {
      throw InvalidTaskDataException('Provide a task ID. Usage: show <id>');
    }
    final task = await _service.getTask(args[0]);
    stdout.writeln('');
    stdout.writeln(task.toDisplay());
  }


  Future<void> _handleStats() async {
    final stats = await _service.getStats();
    stdout.writeln('\n  Task Statistics');
    stdout.writeln('───────────────────────');
    stdout.writeln('  Total    : ${stats["total"]}');
    stdout.writeln('  Pending  : ${stats["pending"]}');
    stdout.writeln('  Completed: ${stats["completed"]}');
    stdout.writeln('  Overdue  : ${stats["overdue"]}');
    stdout.writeln('  Urgent   : ${stats["urgent"]}');
    stdout.writeln('───────────────────────\n');
  }


  void _printHelp() {
    stdout.writeln('''
╔══════════════════════════════════════════════════════╗
║           Dart Task Manager — CLI Help               ║
╚══════════════════════════════════════════════════════╝

USAGE:
  dart run bin/main.dart <command> [options]

COMMANDS:
  add       Add a new task
    --title,    -t  "Task title"         (required)
    --priority, -p  low|medium|high      (default: medium)
    --deadline, -d  YYYY-MM-DD           (optional)
    --urgent,   -u                       (creates UrgentTask)
    --note,     -n  "Escalation note"    (for urgent tasks)

  list      List all tasks
    --sort, -s  priority|deadline|title|createdAt
    --pending   Show only pending tasks
    --done      Show only completed tasks

  complete  Mark a task as completed
    <id>  Task ID

  delete    Remove a task
    <id>  Task ID

  show      Show full details of a task
    <id>  Task ID

  stats     Show task statistics

  help      Show this help message

EXAMPLES:
  dart run bin/main.dart add --title "Buy groceries" --priority high --deadline 2025-12-01
  dart run bin/main.dart add --title "Fix prod bug" --priority high --urgent --note "Server down"
  dart run bin/main.dart list --sort priority
  dart run bin/main.dart list --pending
  dart run bin/main.dart complete abc12345
  dart run bin/main.dart delete abc12345
  dart run bin/main.dart stats
''');
  }


  Map<String, String> _parseFlags(List<String> args) {
    final result = <String, String>{};
    for (int i = 0; i < args.length; i++) {
      final arg = args[i];
      if (arg.startsWith('--')) {
        final key = arg.substring(2);
        if (i + 1 < args.length && !args[i + 1].startsWith('-')) {
          result[key] = args[++i];
        } else {
          result[key] = 'true';
        }
      } else if (arg.startsWith('-')) {
        final key = arg.substring(1);
        if (i + 1 < args.length && !args[i + 1].startsWith('-')) {
          result[key] = args[++i];
        } else {
          result[key] = 'true';
        }
      }
    }
    return result;
  }
}