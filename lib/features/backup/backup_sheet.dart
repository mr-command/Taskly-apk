import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:the_best_todo/core/theme/taskly_colors.dart';
import 'package:the_best_todo/features/backup/backup_service.dart';
import 'package:the_best_todo/features/reminders/reminder_format.dart';

Future<void> showBackupSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _BackupSheet(),
  );
}

class _BackupSheet extends ConsumerStatefulWidget {
  const _BackupSheet();

  @override
  ConsumerState<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends ConsumerState<_BackupSheet> {
  bool _busy = false;
  String? _directory;

  @override
  void initState() {
    super.initState();
    _loadDirectory();
  }

  Future<void> _loadDirectory() async {
    final path = await ref.read(backupServiceProvider).directoryPath();
    if (!mounted) return;
    setState(() => _directory = path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.taskly;
    final backups = ref.watch(availableBackupsProvider).value ?? const [];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: colors.brandGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: colors.accent.withValues(alpha: 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      SolarIconsBold.cloudStorage,
                      color: colors.onGradient,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Backup & restore',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kept outside the app, so your data survives a reinstall.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(
                      SolarIconsOutline.history,
                      size: 19,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Automatic snapshots are on',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _directory == null
                                ? 'Looking for a safe folder…'
                                : 'Saved to $_directory',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: colors.brandGradient,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: colors.accent.withValues(alpha: 0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _backupNow,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    icon: const Icon(SolarIconsBold.cloudUpload, size: 19),
                    label: Text(_busy ? 'Working…' : 'Back up now'),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Restore points',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: _busy
                        ? null
                        : () => ref.invalidate(availableBackupsProvider),
                    icon: Icon(
                      SolarIconsOutline.refresh,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (backups.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        SolarIconsOutline.cloudDownload,
                        size: 26,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No restore points yet',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create one now, or keep using Taskly — new snapshots appear automatically.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                for (final backup in backups.take(8))
                  _BackupTile(
                    snapshot: backup,
                    busy: _busy,
                    onRestore: () => _restore(backup),
                    onDelete: () => _delete(backup),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _backupNow() async {
    setState(() => _busy = true);
    final snapshot = await ref
        .read(backupServiceProvider)
        .createBackup(manual: true);
    if (!mounted) return;

    ref.invalidate(availableBackupsProvider);
    setState(() => _busy = false);
    _toast(
      snapshot == null
          ? 'Could not write a backup. Check the folder permission.'
          : 'Backup saved · ${snapshot.taskCount} tasks, ${snapshot.noteCount} notes',
    );
  }

  Future<void> _restore(BackupSnapshot snapshot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: Text(
          'This replaces everything currently in Taskly with the snapshot from '
          '${_dateLabel(snapshot.createdAt)} (${snapshot.taskCount} tasks, '
          '${snapshot.noteCount} notes). Your current state will be replaced.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(backupServiceProvider).restore(snapshot);
      if (!mounted) return;
      ref.invalidate(availableBackupsProvider);
      _toast('Backup restored. Welcome back.');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Restore failed: $error');
    }
  }

  Future<void> _delete(BackupSnapshot snapshot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this restore point?'),
        content: const Text(
          'The backup file is removed from disk. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await ref.read(backupServiceProvider).deleteBackup(snapshot);
    if (!mounted) return;
    ref.invalidate(availableBackupsProvider);
    _toast('Backup deleted');
  }

  void _toast(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  String _dateLabel(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[value.month - 1]} ${value.day}, ${value.year} · '
        '${formatClock(value)}';
  }
}

class _BackupTile extends StatelessWidget {
  const _BackupTile({
    required this.snapshot,
    required this.busy,
    required this.onRestore,
    required this.onDelete,
  });

  final BackupSnapshot snapshot;
  final bool busy;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.taskly;
    final date = _dateLabel(snapshot.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceMuted.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              SolarIconsOutline.cloudDownload,
              size: 20,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${snapshot.taskCount} tasks · ${snapshot.noteCount} notes · '
                  '${snapshot.categoryCount} categories',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Restore',
            onPressed: busy ? null : onRestore,
            icon: Icon(
              SolarIconsOutline.restart,
              size: 20,
              color: colors.accent,
            ),
          ),
          IconButton(
            tooltip: 'Delete backup',
            onPressed: busy ? null : onDelete,
            icon: Icon(
              SolarIconsOutline.trashBinMinimalistic,
              size: 19,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _dateLabel(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[value.month - 1]} ${value.day}, ${value.year} · '
        '${formatClock(value)}';
  }
}
