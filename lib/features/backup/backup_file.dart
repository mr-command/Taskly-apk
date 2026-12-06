/// A file the backup storage layer knows how to list and read.
class BackupFile {
  const BackupFile({
    required this.path,
    required this.name,
    required this.modified,
  });

  final String path;
  final String name;
  final DateTime modified;
}
