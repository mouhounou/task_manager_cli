# Dart Task Manager CLI

A complete command-line task management application built in pure Dart (no Flutter), demonstrating OOP principles, generics, error handling, and file persistence.

---

##  Features

- **Add tasks** — with title, priority (`low` / `medium` / `high`), optional deadline
- **Urgent tasks** — a subclass of `Task` with an escalation note
- **List tasks** — sortable by priority, deadline, title, or creation date; filterable by status
- **Complete tasks** — mark any task as done
- **Delete tasks** — remove by ID
- **Persist data** — automatically saved to a local `tasks.json` file
- **Stats** — overview of total, pending, completed, overdue, and urgent counts

---

## Architecture

```
lib/
├── exceptions/
│   └── task_exceptions.dart     # Custom exception hierarchy
├── models/
│   └── task.dart                # Abstract Task, RegularTask, UrgentTask
│                                  Interfaces: Serializable, Displayable
├── repositories/
│   ├── task_repository.dart     # Generic Repository<T> + abstract TaskRepository
│   └── json_file_task_repository.dart  # File-backed implementation
└── services/
    ├── task_service.dart        # Business logic
    └── cli_handler.dart         # CLI argument parsing & output
bin/
└── main.dart                    # Entry point
test/
├── in_memory_repository.dart    # Test double (no file I/O)
└── task_test.dart               # 15+ unit tests
```

### Key OOP concepts used

| Concept | Where |
|---|---|
| Abstract class | `Task` (models/task.dart) |
| Inheritance | `RegularTask`, `UrgentTask` extend `Task` |
| Interfaces (`abstract interface`) | `Serializable`, `Displayable` |
| Generics | `Repository<T>` |
| Custom exceptions | `lib/exceptions/task_exceptions.dart` |
| Enums + extensions | `Priority` with `.weight`, `.fromString()` |

---

## 🚀 Getting Started

### Prerequisites

- [Dart SDK](https://dart.dev/get-dart) ≥ 3.0.0

### Install dependencies

```bash
cd dart_task_manager
dart pub get
```

### Run the app

```bash
# Add a regular task
dart run bin/main.dart add --title "Buy groceries" --priority high --deadline 2025-12-01

# Add an urgent task
dart run bin/main.dart add --title "Fix production bug" --priority high --urgent --note "Server down!"

# List all tasks sorted by priority
dart run bin/main.dart list --sort priority

# List only pending tasks
dart run bin/main.dart list --pending

# Show full task details
dart run bin/main.dart show <task-id>

# Mark a task as completed
dart run bin/main.dart complete <task-id>

# Delete a task
dart run bin/main.dart delete <task-id>

# Show statistics
dart run bin/main.dart stats

# Help
dart run bin/main.dart help
```

### Custom storage file

```bash
TASK_FILE=/path/to/my_tasks.json dart run bin/main.dart list
```

---

## Running Tests

```bash
dart test
```

Expected output:

```
00:00 +0: Task model RegularTask is created with correct fields
00:00 +1: Task model UrgentTask carries escalation note
...
00:00 +15: All tests passed!
```

Run with verbose output:

```bash
dart test --reporter expanded
```

---

## Build a native executable

```bash
dart compile exe bin/main.dart -o task_manager
./task_manager add --title "Hello from binary" --priority medium
```

---

##  tasks.json format

```json
[
  {
    "id": "ab3f9c12",
    "type": "urgent",
    "title": "Fix production bug",
    "priority": "high",
    "isCompleted": false,
    "createdAt": "2025-06-01T10:00:00.000",
    "deadline": "2025-06-02",
    "escalationNote": "Server down!"
  }
]
```

---

 Project Structure Philosophy

The code is intentionally layered:

1. **Models** know nothing about persistence or the CLI — pure domain objects.
2. **Repository** handles all I/O behind a generic interface — easy to swap implementations.
3. **Service** contains business logic (sorting, filtering, ID generation) — independently testable.
4. **CLI handler** only parses arguments and formats output — no business logic.

This makes every layer unit-testable in isolation.