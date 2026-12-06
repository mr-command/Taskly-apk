import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_best_todo/core/database/app_database.dart';
import 'package:the_best_todo/core/database/database_provider.dart';
import 'package:the_best_todo/core/notifications/notification_service.dart';
import 'package:the_best_todo/features/priority/model/priority.dart';

/// All task mutations funnel through here so timestamps (createdAt,
/// completedAt) and the matching local notification stay consistent.
class TaskRepository {
  TaskRepository(this._db, this._notifications);

  final AppDatabase _db;
  final NotificationService _notifications;

  int _now() => DateTime.now().millisecondsSinceEpoch;

  Stream<List<TaskData>> watchAll() => _db.selectTasks();

  Future<void> add({
    required String title,
    TaskPriority priority = TaskPriority.medium,
    int? categoryId,
    DateTime? reminderAt,
  }) async {
    final id = await _db.into(_db.task).insert(
      TaskCompanion.insert(
        title: title,
        isCompleted: false,
        priority: Value(priority.index),
        categoryId: Value(categoryId),
        createdAt: Value(_now()),
        reminderAt: Value(reminderAt?.millisecondsSinceEpoch),
      ),
    );

    if (reminderAt != null) {
      await _notifications.scheduleTaskReminder(
        taskId: id,
        title: title,
        when: reminderAt,
      );
    }
  }

  Future<void> setTitle(int id, String title) {
    return _db.updateTitleTask(id, title);
  }

  Future<void> toggleComplete(TaskData task, {bool? value}) async {
    final done = value ?? !task.isCompleted;
    final updated = task.copyWith(
      isCompleted: done,
      completedAt: Value(done ? _now() : null),
    );
    await _db.updateTask(updated);
    await _syncNotification(updated);
  }

  Future<void> setPriority(TaskData task, TaskPriority priority) {
    return _db.updateTask(task.copyWith(priority: priority.index));
  }

  Future<void> setCategory(TaskData task, int? categoryId) {
    return _db.updateTask(
      task.copyWith(categoryId: Value(categoryId)),
    );
  }

  Future<void> setReminder(TaskData task, DateTime? reminderAt) async {
    final updated = task.copyWith(
      reminderAt: Value(reminderAt?.millisecondsSinceEpoch),
    );
    await _db.updateTask(updated);
    await _syncNotification(updated);
  }

  Future<void> delete(int id) async {
    await _notifications.cancelTaskReminder(id);
    await _db.deleteTask(id);
  }

  Future<void> _syncNotification(TaskData task) async {
    if (task.isCompleted || task.reminderAt == null) {
      await _notifications.cancelTaskReminder(task.id);
      return;
    }

    final when = DateTime.fromMillisecondsSinceEpoch(task.reminderAt!);
    if (!when.isAfter(DateTime.now())) {
      await _notifications.cancelTaskReminder(task.id);
      return;
    }

    await _notifications.scheduleTaskReminder(
      taskId: task.id,
      title: task.title,
      when: when,
    );
  }
}

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository(
    ref.watch(dbProvider),
    ref.watch(notificationServiceProvider),
  );
});

final watchTasksProvider = StreamProvider<List<TaskData>>((ref) {
  return ref.watch(taskRepositoryProvider).watchAll();
});
