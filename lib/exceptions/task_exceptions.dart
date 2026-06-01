

class TaskManagerException implements Exception {
  final String message;
  final String? code;

  const TaskManagerException(this.message, {this.code});

  @override
  String toString() => 'TaskManagerException[$code]: $message';
}

class TaskNotFoundException extends TaskManagerException {
  final String taskId;

  TaskNotFoundException(this.taskId)
      : super('Task with id "$taskId" not found.', code: 'TASK_NOT_FOUND');
}

class InvalidTaskDataException extends TaskManagerException {
  InvalidTaskDataException(String message)
      : super(message, code: 'INVALID_DATA');
}

class StorageException extends TaskManagerException {
  StorageException(String message) : super(message, code: 'STORAGE_ERROR');
}

class InvalidPriorityException extends TaskManagerException {
  final String provided;

  InvalidPriorityException(this.provided)
      : super(
    'Invalid priority "$provided". Must be one of: low, medium, high.',
    code: 'INVALID_PRIORITY',
  );
}