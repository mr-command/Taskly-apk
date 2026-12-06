import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:the_best_todo/core/database/app_database.dart';
import 'package:the_best_todo/core/theme/taskly_colors.dart';
import 'package:the_best_todo/features/reminders/reminder_format.dart';
import 'package:the_best_todo/features/reminders/reminder_picker.dart';
import 'package:the_best_todo/features/tasks/data/task_repository.dart';

/// Compact bell + time chip shown on task cards and detail sheets.
class ReminderPill extends StatelessWidget {
  const ReminderPill({
    super.key,
    required this.when,
    this.onTap,
    this.dense = false,
  });

  final DateTime when;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.taskly;
    final overdue = isReminderOverdue(when);
    final tint = overdue ? theme.colorScheme.error : colors.accent;
    final label = overdue
        ? 'Overdue · ${formatReminder(when)}'
        : formatReminder(when);

    final content = Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            overdue
                ? SolarIconsBold.alarm
                : SolarIconsOutline.bellBing,
            size: dense ? 12 : 14,
            color: tint,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

/// Opens the reminder sheet, persists the choice and confirms with a snack.
Future<void> editTaskReminder(
  BuildContext context,
  WidgetRef ref,
  TaskData task,
) async {
  final existing = task.reminderAt == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(task.reminderAt!);
  final choice = await showReminderPicker(context, initial: existing);
  if (choice == null) return;

  await ref.read(taskRepositoryProvider).setReminder(task, choice.value);
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        choice.value == null
            ? 'Reminder removed'
            : 'Reminder set for ${formatReminder(choice.value!)}',
      ),
    ),
  );
}

/// Single tappable row used by the task actions sheet.
class ReminderActionRow extends StatelessWidget {
  const ReminderActionRow({
    super.key,
    required this.task,
    required this.onTap,
  });

  final TaskData task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.taskly;
    final when = task.reminderAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(task.reminderAt!);

    return Material(
      color: colors.surfaceMuted.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  SolarIconsOutline.bellBing,
                  size: 19,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      when == null ? 'Add a reminder' : 'Reminder',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      when == null
                          ? 'Get a notification at the right time'
                          : formatReminder(when),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: when != null && isReminderOverdue(when)
                            ? theme.colorScheme.error
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                when == null
                    ? SolarIconsOutline.addCircle
                    : SolarIconsOutline.pen,
                size: 19,
                color: colors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
