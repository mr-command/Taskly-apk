import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'backup_file.dart';

/// Keeps snapshots outside the app sandbox wherever the platform allows it,
/// so a reinstall can still find the user's data:
/// - Desktop: the real Downloads/Taskly/Backups folder.
/// - Android: public Download/Taskly/Backups when writable, otherwise the
///   app's external files directory.
/// - iOS: the app documents directory.
class BackupStorage {
  const BackupStorage();

  static String? _cachedDirectory;

  Future<String?> directoryPath() async {
    if (_cachedDirectory != null) return _cachedDirectory;

    for (final candidate in await _candidateDirectories()) {
      try {
        final directory = Directory(candidate);
        await directory.create(recursive: true);
        final probe = File(p.join(candidate, '.taskly_probe'));
        await probe.writeAsString('ok', flush: true);
        await probe.delete();
        _cachedDirectory = candidate;
        return candidate;
      } catch (_) {
        // Try the next candidate.
      }
    }

    return null;
  }

  Future<List<String>> _candidateDirectories() async {
    final candidates = <String>[];

    if (Platform.isAndroid) {
      candidates.add('/storage/emulated/0/Download/Taskly/Backups');
      try {
        final external = await getExternalStorageDirectory();
        if (external != null) {
          candidates.add(p.join(external.path, 'Taskly', 'Backups'));
        }
      } catch (_) {}
      try {
        final documents = await getApplicationDocumentsDirectory();
        candidates.add(p.join(documents.path, 'Taskly', 'Backups'));
      } catch (_) {}
    } else if (Platform.isIOS) {
      try {
        final documents = await getApplicationDocumentsDirectory();
        candidates.add(p.join(documents.path, 'Taskly', 'Backups'));
      } catch (_) {}
    } else {
      try {
        final downloads = await getDownloadsDirectory();
        if (downloads != null) {
          candidates.add(p.join(downloads.path, 'Taskly', 'Backups'));
        }
      } catch (_) {}

      final home =
          Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
      if (home != null && home.isNotEmpty) {
        candidates.add(p.join(home, 'Documents', 'Taskly', 'Backups'));
        candidates.add(p.join(home, 'Taskly', 'Backups'));
      }
    }

    try {
      final documents = await getApplicationDocumentsDirectory();
      candidates.add(p.join(documents.path, 'Taskly', 'Backups'));
    } catch (_) {}

    return candidates;
  }

  Future<List<BackupFile>> listFiles() async {
    final directoryPath = await this.directoryPath();
    if (directoryPath == null) return const [];

    try {
      final directory = Directory(directoryPath);
      final files = <BackupFile>[];
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (!name.startsWith('taskly-backup-') || !name.endsWith('.json')) {
          continue;
        }
        try {
          final stat = await entity.stat();
          files.add(
            BackupFile(
              path: entity.path,
              name: name,
              modified: stat.modified,
            ),
          );
        } catch (_) {}
      }
      files.sort((a, b) => b.modified.compareTo(a.modified));
      return files;
    } catch (_) {
      return const [];
    }
  }

  Future<String> writeFile(String name, String contents) async {
    final directoryPath = await this.directoryPath();
    if (directoryPath == null) {
      throw const FileSystemException('No writable backup directory');
    }

    final target = File(p.join(directoryPath, name));
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsString(contents, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await temporary.rename(target.path);
    return target.path;
  }

  Future<String?> readFile(String path) async {
    try {
      return await File(path).readAsString();
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteFile(String path) async {
    try {
      await File(path).delete();
    } catch (_) {}
  }
}
