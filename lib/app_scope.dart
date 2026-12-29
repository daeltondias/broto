import 'package:material_ui/material_ui.dart';

import 'data/habit_store.dart';
import 'services/reminder_service.dart';

/// Disponibiliza o estado para a árvore e reconstrói quem depende dele.
class AppScope extends InheritedNotifier<HabitStore> {
  const AppScope({
    super.key,
    required HabitStore store,
    required this.reminders,
    required super.child,
  }) : super(notifier: store);

  final ReminderService reminders;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  static HabitStore storeOf(BuildContext context) => of(context).notifier!;
}
