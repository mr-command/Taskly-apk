import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_best_todo/core/navigation/app_shell.dart';
import 'package:the_best_todo/core/navigation/nav_state.dart';
import 'package:the_best_todo/core/notifications/notification_service.dart';
import 'package:the_best_todo/core/themes/app_theme.dart';
import 'package:the_best_todo/core/theme/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notifications = NotificationService();
  late final ProviderContainer container;

  await notifications.init(
    onSelect: (_) {
      container.read(selectedTabProvider.notifier).select(1);
    },
  );

  container = ProviderContainer(
    overrides: [notificationServiceProvider.overrideWithValue(notifications)],
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TasklyApp(),
    ),
  );
}

class TasklyApp extends ConsumerWidget {
  const TasklyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(isDarkModeProvider);

    return MaterialApp(
      title: 'Taskly',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 240),
      themeAnimationCurve: Curves.easeOutCubic,
      home: const AppShell(),
    );
  }
}
