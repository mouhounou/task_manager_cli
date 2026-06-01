import 'dart:convert';
import '../exceptions/task_exceptions.dart';

enum Priority { low, medium, high }

extension PriorityExtension on Priority {
  String get label => name;

  int get weight {
    switch (this) {
      case Priority.low:
        return 1;
      case Priority.medium:
        return 2;
      case Priority.high:
        return 3;
    }
  }

  static Priority fromString(String value) {
    switch (value.toLowerCase()) {
      case 'low':
        return Priority.low;
      case 'medium':
        return Priority.medium;
      case 'high':
        return Priority.high;
      default:
        throw InvalidPriorityException(value);
    }
  }
}


abstract class Serializable {
  Map<String, dynamic> toJson();
  String toJsonString() => jsonEncode(toJson());
}

abstract interface class Displayable {
  String toDisplay();
  String toShortDisplay();
}


abstract class Task extends Serializable implements Displayable {
  final String id;
  String title;
  Priority priority;
  bool isCompleted;
  final DateTime createdAt;
  DateTime? deadline;

  Task({
    required this.id,
    required this.title,
    required this.priority,
    this.isCompleted = false,
    DateTime? createdAt,
    this.deadline,
  }) : createdAt = createdAt ?? DateTime.now() {
    if (title.trim().isEmpty) {
      throw InvalidTaskDataException('Task title cannot be empty.');
    }
  }

  void complete() => isCompleted = true;

  String get typeLabel;

  bool get isOverdue {
    if (deadline == null || isCompleted) return false;
    return DateTime.now().isAfter(deadline!);
  }

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': typeLabel,
    'title': title,
    'priority': priority.label,
    'isCompleted': isCompleted,
    'createdAt': createdAt.toIso8601String(),
    'deadline': deadline?.toIso8601String(),
  };

  @override
  String toShortDisplay() {
    final status = isCompleted ? '✓' : (isOverdue ? '!' : '○');
    final dl = deadline != null
        ? ' | due: ${deadline!.toLocal().toString().substring(0, 10)}'
        : '';
    return '[$status] [${priority.label.toUpperCase()}] $title$dl';
  }

  @override
  String toDisplay() {
    final buf = StringBuffer();
    buf.writeln('┌─ ${typeLabel.toUpperCase()} TASK ─────────────────────────');
    buf.writeln('│ ID       : $id');
    buf.writeln('│ Title    : $title');
    buf.writeln('│ Priority : ${priority.label}');
    buf.writeln('│ Status   : ${isCompleted ? "completed ✓" : (isOverdue ? "OVERDUE ⚠" : "pending")}');
    buf.writeln('│ Created  : ${createdAt.toLocal().toString().substring(0, 16)}');
    if (deadline != null) {
      buf.writeln('│ Deadline : ${deadline!.toLocal().toString().substring(0, 10)}');
    }
    buf.write('└───────────────────────────────────────────────');
    return buf.toString();
  }

  static Task fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? 'regular';
    final priority =
    PriorityExtension.fromString(json['priority'] as String? ?? 'low');
    final deadline = json['deadline'] != null
        ? DateTime.parse(json['deadline'] as String)
        : null;
    final createdAt = json['createdAt'] != null
        ? DateTime.parse(json['createdAt'] as String)
        : null;

    if (type == 'urgent') {
      return UrgentTask(
        id: json['id'] as String,
        title: json['title'] as String,
        priority: priority,
        isCompleted: json['isCompleted'] as bool? ?? false,
        createdAt: createdAt,
        deadline: deadline,
        escalationNote: json['escalationNote'] as String? ?? '',
      );
    }

    return RegularTask(
      id: json['id'] as String,
      title: json['title'] as String,
      priority: priority,
      isCompleted: json['isCompleted'] as bool? ?? false,
      createdAt: createdAt,
      deadline: deadline,
    );
  }
}


class RegularTask extends Task {
  RegularTask({
    required super.id,
    required super.title,
    required super.priority,
    super.isCompleted,
    super.createdAt,
    super.deadline,
  });

  @override
  String get typeLabel => 'regular';
}

class UrgentTask extends Task {
  String escalationNote;

  UrgentTask({
    required super.id,
    required super.title,
    required super.priority,
    super.isCompleted,
    super.createdAt,
    super.deadline,
    this.escalationNote = '',
  });

  @override
  String get typeLabel => 'urgent';

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'escalationNote': escalationNote,
  };

  @override
  String toDisplay() {
    final base = super.toDisplay();
    if (escalationNote.isNotEmpty) {
      return base.replaceFirst(
        '└───────────────────────────────────────────────',
        '│ Note     : $escalationNote\n└───────────────────────────────────────────────',
      );
    }
    return base;
  }
}