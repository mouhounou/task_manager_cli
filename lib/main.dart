import 'package:flutter/material.dart';
import 'package:learn/repositories/task_repository.dart';
import 'package:learn/services/task_service.dart';
import 'package:learn/models/task.dart';


class InMemoryTaskRepository extends TaskRepository {
  @override
  Future<void> load() async {}
  @override
  Future<void> save() async {}
}


void main() {
  final repo = InMemoryTaskRepository();
  final service = TaskService(repo);
  runApp(TaskManagerApp(service: service));
}

class TaskManagerApp extends StatelessWidget {
  final TaskService service;
  const TaskManagerApp({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
      home: TaskListScreen(service: service),
    );
  }
}


class TaskListScreen extends StatefulWidget {
  final TaskService service;
  const TaskListScreen({super.key, required this.service});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  List<Task> _tasks = [];
  final _titleCtrl = TextEditingController();
  String _priority = 'medium';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final tasks = await widget.service.listTasks();
    setState(() => _tasks = tasks);
  }

  Future<void> _addTask() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    await widget.service.addTask(title: title, priorityStr: _priority);
    _titleCtrl.clear();
    await _refresh();
  }

  Future<void> _complete(String id) async {
    await widget.service.completeTask(id);
    await _refresh();
  }

  Future<void> _delete(String id) async {
    await widget.service.deleteTask(id);
    await _refresh();
  }

  Color _priorityColor(Priority p) {
    switch (p) {
      case Priority.high:   return Colors.red.shade400;
      case Priority.medium: return Colors.orange.shade400;
      case Priority.low:    return Colors.green.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Manager'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ── Formulaire d'ajout ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nouvelle tâche',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addTask(),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _priority,
                  items: ['low', 'medium', 'high']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() => _priority = v!),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _addTask,
                  child: const Text('Ajouter'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // ── Liste des tâches ──
          Expanded(
            child: _tasks.isEmpty
                ? const Center(
              child: Text(
                'Aucune tâche pour le moment.',
                style: TextStyle(color: Colors.grey),
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _tasks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final t = _tasks[i];
                return ListTile(
                  leading: IconButton(
                    icon: Icon(
                      t.isCompleted
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: t.isCompleted
                          ? Colors.green
                          : Colors.grey,
                    ),
                    onPressed: t.isCompleted ? null : () => _complete(t.id),
                  ),
                  title: Text(
                    t.title,
                    style: TextStyle(
                      decoration: t.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: t.isCompleted ? Colors.grey : null,
                    ),
                  ),
                  subtitle: Text(t.priority.label),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _priorityColor(t.priority),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red),
                        onPressed: () => _delete(t.id),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }
}