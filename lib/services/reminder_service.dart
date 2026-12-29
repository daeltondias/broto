import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/habit_store.dart';
import '../models/habit.dart';

/// Lembretes locais.
///
/// No Android e iOS as notificações são agendadas no sistema. No navegador não
/// existe agendamento, então um timer dispara o aviso enquanto a aba estiver
/// aberta.
class ReminderService {
  ReminderService(this._store);

  final HabitStore _store;
  final _plugin = FlutterLocalNotificationsPlugin();

  bool _ready = false;
  Timer? _webTimer;
  final Set<String> _sentOnWeb = {};
  Future<void> _queue = Future.value();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'habit_reminders',
      'Lembretes de hábitos',
      channelDescription: 'Avisos no horário escolhido para cada hábito',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      if (!kIsWeb) {
        tz_data.initializeTimeZones();
        try {
          final zone = await FlutterTimezone.getLocalTimezone();
          tz.setLocalLocation(tz.getLocation(zone.identifier));
        } catch (error) {
          debugPrint('Fuso horário desconhecido, usando UTC: $error');
        }
      }
      _ready = true;
    } catch (error) {
      debugPrint('Notificações indisponíveis: $error');
      return;
    }

    _store.onScheduleChanged = () => sync();
    if (kIsWeb) {
      _webTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => _checkWebReminders(),
      );
    } else {
      await sync();
    }
  }

  /// Pede permissão ao usuário. Deve ser chamado a partir de um toque.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      if (kIsWeb) {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        return await web?.requestNotificationsPermission() ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? true;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (error) {
      debugPrint('Falha ao pedir permissão: $error');
      return false;
    }
  }

  Future<bool> showTest() async {
    if (!await requestPermission()) return false;
    try {
      await _plugin.show(
        id: 0,
        title: 'Broto',
        body: 'Os lembretes estão funcionando!',
        notificationDetails: _details,
      );
      return true;
    } catch (error) {
      debugPrint('Falha ao exibir notificação: $error');
      return false;
    }
  }

  /// Reagenda tudo. As chamadas são enfileiradas para não se atropelarem.
  Future<void> sync() {
    if (!_ready || kIsWeb) return Future.value();
    return _queue = _queue.then((_) => _reschedule()).catchError((Object e) {
      debugPrint('Falha ao agendar lembretes: $e');
    });
  }

  Future<void> _reschedule() async {
    await _plugin.cancelAll();
    if (!_store.remindersEnabled) return;
    for (final habit in _store.habits) {
      final minutes = habit.reminderMinutes;
      if (minutes == null) continue;
      // Um agendamento diário poupa o limite de 64 notificações do iOS.
      if (habit.weekdays.length == 7) {
        await _schedule(habit, habit.id * 10, null, minutes);
      } else {
        for (final weekday in habit.weekdays) {
          await _schedule(habit, habit.id * 10 + weekday, weekday, minutes);
        }
      }
    }
  }

  Future<void> _schedule(Habit habit, int id, int? weekday, int minutes) {
    final now = tz.TZDateTime.now(tz.local);
    var offset = 0;
    late tz.TZDateTime when;
    do {
      when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + offset++,
        minutes ~/ 60,
        minutes % 60,
      );
    } while (!when.isAfter(now) ||
        (weekday != null && when.weekday != weekday));

    return _plugin.zonedSchedule(
      id: id,
      title: habit.name,
      body: _bodyFor(habit),
      scheduledDate: when,
      notificationDetails: _details,
      // Modo inexato: dispensa a permissão de alarme exato do Android.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: weekday == null
          ? DateTimeComponents.time
          : DateTimeComponents.dayOfWeekAndTime,
    );
  }

  String _bodyFor(Habit habit) => habit.goal.isEmpty
      ? 'Hora do seu hábito. Mantenha a sequência!'
      : 'Meta: ${habit.goal}. Mantenha a sequência!';

  Future<void> _checkWebReminders() async {
    if (!_store.remindersEnabled) return;
    final now = _store.now;
    final minute = now.hour * 60 + now.minute;
    for (final habit in _store.habitsOn(now)) {
      if (habit.reminderMinutes != minute || habit.isDoneOn(now)) continue;
      if (!_sentOnWeb.add('${habit.id}-${dayKey(now)}-$minute')) continue;
      try {
        await _plugin.show(
          id: habit.id,
          title: habit.name,
          body: _bodyFor(habit),
        );
      } catch (error) {
        debugPrint('Falha ao exibir lembrete: $error');
      }
    }
  }

  void dispose() => _webTimer?.cancel();
}
