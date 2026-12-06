import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:the_best_todo/core/database/app_database.dart';
import 'package:the_best_todo/core/navigation/app_shell.dart';
import 'package:the_best_todo/core/navigation/taskly_nav_bar.dart';
import 'package:the_best_todo/core/themes/app_theme.dart';
import 'package:the_best_todo/features/category/data/category_repository.dart';
import 'package:the_best_todo/features/notes/data/note_repository.dart';
import 'package:the_best_todo/features/tasks/data/task_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App shell renders tabs and Empty states', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchTasksProvider.overrideWith(
            (ref) => Stream<List<TaskData>>.empty(),
          ),
          watchNotesProvider.overrideWith(
            (ref) => Stream<List<NoteData>>.empty(),
          ),
          watchCategoriesProvider.overrideWith(
            (ref) => Stream<List<CategoryData>>.empty(),
          ),
        ],
        child: MaterialApp(theme: lightTheme, home: const AppShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Taskly'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(TasklyNavBar), findsOneWidget);

    await tester.tap(find.byIcon(SolarIconsOutline.listCheck).first);
    await tester.pumpAndSettle();

    expect(find.text('Tasks'), findsWidgets);
    expect(find.text('0 tasks in total'), findsOneWidget);
  });
}
