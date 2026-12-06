import 'backup_file.dart';

/// Web fallback: the platform has no persistent file system for this app, so
/// backups quietly become a no-op instead of breaking the build.
class BackupStorage {
  const BackupStorage();

  Future<String?> directoryPath() async => null;

  Future<List<BackupFile>> listFiles() async => const [];

  Future<String> writeFile(String name, String contents) async =>
      throw UnsupportedError('Backups are not available on this platform');

  Future<String?> readFile(String path) async => null;

  Future<void> deleteFile(String path) async {}
}
