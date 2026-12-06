import 'package:flutter/material.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:the_best_todo/core/theme/taskly_colors.dart';
import 'package:the_best_todo/features/reminders/reminder_format.dart';

/// Tri-state result: `null` means the sheet was dismissed, while a
/// [ReminderChoice] with a null date means "remove the reminder".
class ReminderChoice {
  const ReminderChoice(this.value);

  final DateTime? value;
}

Future<ReminderChoice?> showReminderPicker(
  BuildContext context, {
  DateTime? initial,
}) {
  return showModalBottomSheet<ReminderChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _ReminderSheet(initial: initial),
  );
}

class _ReminderSheet extends StatelessWidget {
  const _ReminderSheet({this.initial});

  final DateTime? initial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.taskly;
    final now = DateTime.now();

    final inAnHour = now.add(const Duration(hours: 1));
    var tonight = DateTime(now.year, now.month, now.day, 20);
    if (!tonight.isAfter(now)) {
      tonight = tonight.add(const Duration(days: 1));
    }
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
      9,
    );

    return SafeArea(
      top: false,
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
                    SolarIconsBold.alarm,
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
                        'Set a reminder',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Taskly will nudge you right on time.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (initial != null) ...[
              _ChoiceTile(
                icon: SolarIconsOutline.bellOff,
                title: 'Remove reminder',
                subtitle: 'Currently ${formatReminder(initial!)}',
                danger: true,
                onTap: () => Navigator.pop(
                  context,
                  const ReminderChoice(null),
                ),
              ),
              const SizedBox(height: 8),
            ],
            _ChoiceTile(
              icon: SolarIconsOutline.clockCircle,
              title: 'In an hour',
              subtitle: formatReminder(inAnHour),
              onTap: () =>
                  Navigator.pop(context, ReminderChoice(inAnHour)),
            ),
            _ChoiceTile(
              icon: SolarIconsOutline.bellBing,
              title: 'Tonight',
              subtitle: formatReminder(tonight),
              onTap: () =>
                  Navigator.pop(context, ReminderChoice(tonight)),
            ),
            _ChoiceTile(
              icon: SolarIconsOutline.calendarMark,
              title: 'Tomorrow morning',
              subtitle: formatReminder(tomorrow),
              onTap: () =>
                  Navigator.pop(context, ReminderChoice(tomorrow)),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => _pickCustom(context),
                icon: Icon(
                  SolarIconsOutline.calendar,
                  size: 18,
                  color: colors.accent,
                ),
                label: const Text('Pick a date & time'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.accent,
                  side: BorderSide(color: colors.border),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCustom(BuildContext context) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        initial ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (time == null || !context.mounted) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!selected.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a time in the future.')),
      );
      return;
    }

    Navigator.pop(context, ReminderChoice(selected));
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.taskly;
    final tint = danger ? theme.colorScheme.error : colors.accent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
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
                    color: tint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 19, color: tint),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  SolarIconsOutline.altArrowRight,
                  size: 18,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
