import 'package:flutter/material.dart';
import 'package:the_best_todo/core/theme/taskly_colors.dart';
import 'package:the_best_todo/features/notes/model/note_palette.dart';

/// Compact per-note accent picker shared by quick-add and the editor.
class NoteColorPicker extends StatelessWidget {
  const NoteColorPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<TasklyColors>()!;

    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (var index = 0; index < noteAccentColors.length; index++)
          GestureDetector(
            onTap: () => onSelected(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: noteAccentColors[index],
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected == index
                      ? theme.colorScheme.onSurface
                      : Colors.transparent,
                  width: 2,
                ),
                boxShadow: [
                  if (selected == index)
                    BoxShadow(
                      color: colors.accent.withValues(alpha: 0.18),
                      blurRadius: 6,
                    ),
                ],
              ),
              child: selected == index
                  ? const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
