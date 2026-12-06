// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_best_todo/core/database/app_database.dart';
import 'package:the_best_todo/core/database/database_provider.dart';
import 'package:the_best_todo/core/notifications/notification_service.dart';

import 'backup_file.dart';
import 'backup_storage.dart';

class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Lightweight summary shown in the backup/restore sheet.
class BackupSnapshot {
  const BackupSnapshot({
    required this.path,
    required this.fileName,
    required this.createdAt,
    required this.taskCount,
    required this.noteCount,
    required this.categoryCount,
  });

  final String path;
  final String fileName;
  final DateTime createdAt;
  final int taskCount;
  final int noteCount;
  final int categoryCount;

  int get totalItems => taskCount + noteCount;
}

/// Owns the JSON snapshot format, automatic debounced backups and full
/// database restores. Snapshots intentionally live outside the app sandbox
/// (see [BackupStorage]) so reinstalling does not orphan the user's history.
class BackupService {
  BackupService({
    required AppDatabase db,
    required NotificationService notifications,
    BackupStorage storage = const BackupStorage(),
  }) : _db = db,
       _notifications = notifications,
       _storage = storage;

  static const schemaVersion = 2;
  static const maxSnapshots = 24;
  static const _debounceDuration = Duration(seconds: 2);

  final AppDatabase _db;
  final NotificationService _notifications;
  final BackupStorage _storage;

  Timer? _timer;
  String? _lastSignature;

  Future<String?> directoryPath() => _storage.directoryPath();

  void scheduleBackup() {
    _timer?.cancel();
    _timer = Timer(_debounceDuration, () {
      createBackup();
    });
  }

  Future<BackupSnapshot?> createBackup({bool manual = false}) async {
    try {
      final tasks = await _db.select(_db.task).get();
      final notes = await _db.select(_db.note).get();
      final categories = await _db.select(_db.category).get();

      // Never let a fresh, empty install overwrite a good backup.
      if (!manual && tasks.isEmpty && notes.isEmpty) return null;

      final tasksJson = [for (final task in tasks) _taskToJson(task)];
      final notesJson = [for (final note in notes) _noteToJson(note)];
      final categoriesJson = [
        for (final category in categories) _categoryToJson(category),
      ];

      final signature = jsonEncode({
        'tasks': tasksJson,
        'notes': notesJson,
        'categories': categoriesJson,
      });
      if (!manual && signature == _lastSignature) return null;
      _lastSignature = signature;

      final now = DateTime.now();
      final payload = {
        'app': 'taskly',
        'version': schemaVersion,
        'createdAt': now.millisecondsSinceEpoch,
        'counts': {
          'tasks': tasks.length,
          'notes': notes.length,
          'categories': categories.length,
        },
        'tasks': tasksJson,
        'notes': notesJson,
        'categories': categoriesJson,
      };

      final name = 'taskly-backup-${_stamp(now)}.json';
      final path = await _storage.writeFile(
        name,
        const JsonEncoder.withIndent('  ').convert(payload),
      );

      await _prune();

      return BackupSnapshot(
        path: path,
        fileName: name,
        createdAt: now,
        taskCount: tasks.length,
        noteCount: notes.length,
        categoryCount: categories.length,
      );
    } catch (error) {
      debugPrint('Taskly: backup failed ($error)');
      return null;
    }
  }

  Future<List<BackupSnapshot>> listBackups() async {
    try {
      final files = await _storage.listFiles();
      final snapshots = <BackupSnapshot>[];

      for (final file in files) {
        final snapshot = await _snapshotFromFile(file);
        if (snapshot != null) snapshots.add(snapshot);
      }

      snapshots.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return snapshots;
    } catch (error) {
      debugPrint('Taskly: could not list backups ($error)');
      return const [];
    }
  }

  Future<void> restore(BackupSnapshot snapshot) async {
    final raw = await _storage.readFile(snapshot.path);
    if (raw == null) {
      throw const BackupException('That backup file could not be read.');
    }

    final map = _decode(raw);
    final version = _int(map['version']) ?? 0;
    if (map['app'] != 'taskly' || version < 1 || version > schemaVersion) {
      throw const BackupException('This backup was made by a newer Taskly.');
    }

    final tasks = _list(map['tasks']).map(_taskFromJson).toList();
    final notes = _list(map['notes']).map(_noteFromJson).toList();
    final categories = _list(map['categories']).map(_categoryFromJson).toList();

    await _db.transaction(() async {
      await _db.delete(_db.task).go();
      await _db.delete(_db.note).go();
      await _db.delete(_db.category).go();

      await _db.batch((batch) {
        if (categories.isNotEmpty) {
          batch.insertAll(_db.category, categories);
        }
        if (notes.isNotEmpty) {
          batch.insertAll(_db.note, notes);
        }
        if (tasks.isNotEmpty) {
          batch.insertAll(_db.task, tasks);
        }
      });
    });

    await _notifications.cancelAllReminders();
    final now = DateTime.now();
    for (final task in tasks) {
      final reminderAt = task.reminderAt.value;
      if (task.isCompleted.value || reminderAt == null) continue;
      final when = DateTime.fromMillisecondsSinceEpoch(reminderAt);
      if (!when.isAfter(now)) continue;
      await _notifications.scheduleTaskReminder(
        taskId: task.id.value,
        title: task.title.value,
        when: when,
      );
    }

    _lastSignature = null;
  }

  Future<void> deleteBackup(BackupSnapshot snapshot) async {
    await _storage.deleteFile(snapshot.path);
  }

  Future<void> _prune() async {
    final files = await _storage.listFiles();
    if (files.length <= maxSnapshots) return;

    final sorted = [...files]..sort((a, b) => b.modified.compareTo(a.modified));
    for (final stale in sorted.skip(maxSnapshots)) {
      await _storage.deleteFile(stale.path);
    }
  }

  Future<BackupSnapshot?> _snapshotFromFile(BackupFile file) async {
    try {
      final raw = await _storage.readFile(file.path);
      if (raw == null) return null;
      final map = _decode(raw);
      if (map['app'] != 'taskly') return null;

      final counts = map['counts'];
      final createdAt = _int(map['createdAt']) != null
          ? DateTime.fromMillisecondsSinceEpoch(_int(map['createdAt'])!)
          : file.modified;

      return BackupSnapshot(
        path: file.path,
        fileName: file.name,
        createdAt: createdAt,
        taskCount: counts is Map ? _int(counts['tasks']) ?? 0 : 0,
        noteCount: counts is Map ? _int(counts['notes']) ?? 0 : 0,
        categoryCount: counts is Map ? _int(counts['categories']) ?? 0 : 0,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const BackupException('That file is not a Taskly backup.');
    }
    return decoded;
  }

  List<dynamic> _list(Object? value) => value is List ? value : const [];

  int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  bool _bool(Object? value) => value is bool ? value : false;

  Map<String, dynamic> _taskToJson(TaskData task) => {
    'id': task.id,
    'title': task.title,
    'isCompleted': task.isCompleted,
    'priority': task.priority,
    'categoryId': task.categoryId,
    'createdAt': task.createdAt,
    'completedAt': task.completedAt,
    'reminderAt': task.reminderAt,
  };

  Map<String, dynamic> _noteToJson(NoteData note) => {
    'id': note.id,
    'title': note.title,
    'content': note.content,
    'createdAt': note.createdAt,
    'color': note.color,
    'updatedAt': note.updatedAt,
  };

  Map<String, dynamic> _categoryToJson(CategoryData category) => {
    'id': category.id,
    'name': category.name,
    'color': category.color,
    'icon': category.icon,
    'sortOrder': category.sortOrder,
  };

  TaskCompanion _taskFromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    return TaskCompanion.insert(
      id: Value(_int(map['id']) ?? 0),
      title: map['title'] is String ? map['title'] as String : 'Untitled task',
      isCompleted: _bool(map['isCompleted']),
      priority: Value(_int(map['priority']) ?? 2),
      categoryId: Value(_int(map['categoryId'])),
      createdAt: Value(_int(map['createdAt']) ?? 0),
      completedAt: Value(_int(map['completedAt'])),
      reminderAt: Value(_int(map['reminderAt'])),
    );
  }

  NoteCompanion _noteFromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    final createdAt = _int(map['createdAt']) ?? 0;
    return NoteCompanion.insert(
      id: Value(_int(map['id']) ?? 0),
      title: map['title'] is String ? map['title'] as String : 'Untitled note',
      content: map['content'] is String ? map['content'] as String : '',
      createdAt: Value(createdAt),
      color: Value(_int(map['color']) ?? 0),
      updatedAt: Value(_int(map['updatedAt']) ?? createdAt),
    );
  }

  CategoryCompanion _categoryFromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    return CategoryCompanion.insert(
      id: Value(_int(map['id']) ?? 0),
      name: map['name'] is String ? map['name'] as String : 'Category',
      color: _int(map['color']) ?? 0xFF6C5CE7,
      icon: map['icon'] is String ? map['icon'] as String : 'generic',
      sortOrder: Value(_int(map['sortOrder']) ?? 0),
    );
  }

  String _stamp(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}'
        'T${two(value.hour)}-${two(value.minute)}-${two(value.second)}'
        '-${value.millisecond.toString().padLeft(3, '0')}';
  }
}

final backupStorageProvider = Provider<BackupStorage>(
  (ref) => const BackupStorage(),
);

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    db: ref.watch(dbProvider),
    notifications: ref.watch(notificationServiceProvider),
    storage: ref.watch(backupStorageProvider),
  );
});

final availableBackupsProvider = FutureProvider<List<BackupSnapshot>>((
  ref,
) async {
  try {
    return await ref.watch(backupServiceProvider).listBackups();
  } catch (_) {
    return const [];
  }
});
