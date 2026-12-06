import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:the_best_todo/core/theme/taskly_colors.dart';

/// Rendered Markdown using Taskly's monochrome type and surfaces.
class NoteMarkdown extends StatelessWidget {
  const NoteMarkdown({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<TasklyColors>()!;
    final body = theme.textTheme.bodyMedium?.copyWith(height: 1.55);
    final mono = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      fontFamily: 'monospace',
      fontSize: 12.5,
      height: 1.45,
      color: theme.colorScheme.onSurface,
      backgroundColor: colors.surfaceMuted,
    );

    final styleSheet = MarkdownStyleSheet(
      p: body,
      pPadding: EdgeInsets.zero,
      a: body?.copyWith(
        color: theme.colorScheme.onSurface,
        decoration: TextDecoration.underline,
        decorationColor: colors.textSecondary,
      ),
      em: body?.copyWith(fontStyle: FontStyle.italic),
      strong: body?.copyWith(fontWeight: FontWeight.w700),
      del: body?.copyWith(
        decoration: TextDecoration.lineThrough,
        color: colors.textSecondary,
      ),
      code: mono,
      h1: theme.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      h2: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      h3: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      h4: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
      h5: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
      h6: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
      blockSpacing: 12,
      listIndent: 20,
      listBullet: body,
      blockquote: body?.copyWith(color: colors.textSecondary),
      blockquotePadding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      blockquoteDecoration: BoxDecoration(
        color: colors.surfaceMuted.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: colors.accent, width: 3),
        ),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      tableHead: body?.copyWith(fontWeight: FontWeight.w700),
      tableBody: body,
      tableBorder: TableBorder.all(color: colors.border),
      tableCellsPadding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      checkbox: body?.copyWith(color: colors.textSecondary),
    );

    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: styleSheet,
      onTapLink: (text, href, title) {
        if (href == null) return;
        Clipboard.setData(ClipboardData(text: href));
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Link copied')));
      },
    );
  }
}

/// Short, syntax-free excerpt for compact cards.
String markdownPreview(String source) {
  var text = source
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' code ')
      .replaceAllMapped(
        RegExp(r'!\[([^\]]*)\]\([^)]*\)'),
        (match) => match.group(1) ?? '',
      )
      .replaceAllMapped(
        RegExp(r'\[([^\]]*)\]\([^)]*\)'),
        (match) => match.group(1) ?? '',
      )
      .replaceAll(RegExp(r'^\s{0,3}[>#]+\s?', multiLine: true), '')
      .replaceAll(RegExp(r'[*_~`]'), '')
      .replaceAll(RegExp(r'^\s*[-+]\s+', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*\d+\.\s+', multiLine: true), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (text.isEmpty) return 'Empty note';
  return text;
}
