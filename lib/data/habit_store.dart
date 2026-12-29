import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';

enum DayStatus {
  /// Nada agendado, ou dia no futuro.
  none,

  /// Hoje, ainda sem nenhuma conclusão.
  pending,
  partial,
  complete,
  missed,
}

/// Estado do app: hábitos, preferências e regras de sequência.
class HabitStore extends ChangeNotifier {
  HabitStore(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _load();
  }

  static const _habitsKey = 'habits';
  static const _nameKey = 'userName';
  static const _remindersKey = 'remindersEnabled';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  final List<Habit> _habits = [];
  String _userName = '';
  bool _remindersEnabled = true;

  /// Chamado quando algo que afeta os lembretes muda.
  VoidCallback? onScheduleChanged;

  DateTime get now => _clock();
  DateTime get today => dateOnly(_clock());
  List<Habit> get habits => List.unmodifiable(_habits);
  String get userName => _userName;
  bool get remindersEnabled => _remindersEnabled;

  void _load() {
    _userName = _prefs.getString(_nameKey) ?? '';
    _remindersEnabled = _prefs.getBool(_remindersKey) ?? true;
    final raw = _prefs.getString(_habitsKey);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      _habits.addAll(
        list.map((e) => Habit.fromJson(e as Map<String, dynamic>)),
      );
    } catch (error) {
      // Guarda o conteúdo ilegível para não sobrescrevê-lo sem volta.
      _prefs.setString('${_habitsKey}_backup', raw);
      debugPrint('Não foi possível ler os hábitos salvos: $error');
    }
  }

  Future<void> _saveHabits() => _prefs.setString(
    _habitsKey,
    jsonEncode(_habits.map((h) => h.toJson()).toList()),
  );

  Habit? byId(int id) {
    for (final h in _habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  int get _nextId => _habits.fold(0, (max, h) => h.id > max ? h.id : max) + 1;

  Habit addHabit({
    required String name,
    required String iconKey,
    required int colorValue,
    String goal = '',
    Set<int>? weekdays,
    int? reminderMinutes,
  }) {
    final habit = Habit(
      id: _nextId,
      name: name,
      goal: goal,
      iconKey: iconKey,
      colorValue: colorValue,
      createdAt: today,
      weekdays: weekdays,
      reminderMinutes: reminderMinutes,
    );
    _habits.add(habit);
    _changed(schedule: true);
    return habit;
  }

  /// Persiste alterações feitas diretamente em um hábito.
  void updateHabit(Habit habit) => _changed(schedule: true);

  void removeHabit(int id) {
    _habits.removeWhere((h) => h.id == id);
    _changed(schedule: true);
  }

  /// Marca ou desmarca um hábito. Dias futuros ou não agendados são ignorados.
  void toggleDone(Habit habit, DateTime day) {
    if (dateOnly(day).isAfter(today) || !habit.isScheduledOn(day)) return;
    final key = dayKey(day);
    if (!habit.doneDays.remove(key)) habit.doneDays.add(key);
    _changed();
  }

  void setUserName(String name) {
    _userName = name.trim();
    _prefs.setString(_nameKey, _userName);
    notifyListeners();
  }

  void setRemindersEnabled(bool value) {
    _remindersEnabled = value;
    _prefs.setBool(_remindersKey, value);
    notifyListeners();
    onScheduleChanged?.call();
  }

  void clearAll() {
    _habits.clear();
    _changed(schedule: true);
  }

  void addSampleHabits() {
    addHabit(
      name: 'Yoga',
      goal: '30 min',
      iconKey: 'yoga',
      colorValue: 0xFF7E57C2,
    );
    addHabit(
      name: 'Exercício',
      goal: '45 min',
      iconKey: 'fitness',
      colorValue: 0xFFEF6C00,
    );
    addHabit(
      name: 'Beber água',
      goal: '2,5 L',
      iconKey: 'water',
      colorValue: 0xFF0288D1,
    );
    addHabit(
      name: 'Leitura',
      goal: '1 h',
      iconKey: 'book',
      colorValue: 0xFF6D4C41,
    );
  }

  /// Atualiza as telas (ex.: virou o dia com o app aberto).
  void refresh() => notifyListeners();

  void _changed({bool schedule = false}) {
    _saveHabits();
    notifyListeners();
    if (schedule) onScheduleChanged?.call();
  }

  // ---------------------------------------------------------------- Consultas

  List<Habit> habitsOn(DateTime day) =>
      _habits.where((h) => h.isScheduledOn(day)).toList();

  DayStatus statusOn(DateTime day) {
    final date = dateOnly(day);
    if (date.isAfter(today)) return DayStatus.none;
    final scheduled = habitsOn(date);
    if (scheduled.isEmpty) return DayStatus.none;
    final done = scheduled.where((h) => h.isDoneOn(date)).length;
    if (done == scheduled.length) return DayStatus.complete;
    if (done > 0) return DayStatus.partial;
    return date == today ? DayStatus.pending : DayStatus.missed;
  }

  DateTime? _firstDay(Iterable<Habit> habits) {
    DateTime? first;
    for (final h in habits) {
      final d = dateOnly(h.createdAt);
      if (first == null || d.isBefore(first)) first = d;
    }
    return first;
  }

  /// Sequência atual e recorde. Dias sem nada agendado não quebram a sequência,
  /// e o dia de hoje só conta depois de concluído.
  ({int current, int best}) _streaks(Iterable<Habit> habits) {
    final first = _firstDay(habits);
    if (first == null) return (current: 0, best: 0);
    var run = 0;
    var best = 0;
    for (var d = first; !d.isAfter(today); d = addDays(d, 1)) {
      final scheduled = habits.where((h) => h.isScheduledOn(d));
      if (scheduled.isEmpty) continue;
      if (scheduled.every((h) => h.isDoneOn(d))) {
        run++;
        if (run > best) best = run;
      } else if (d != today) {
        run = 0;
      }
    }
    return (current: run, best: best);
  }

  ({int current, int best}) get overallStreak => _streaks(_habits);

  ({int current, int best}) habitStreak(Habit habit) => _streaks([habit]);

  /// Conclusões e total agendado entre [from] e [to] (até hoje).
  ({int done, int total}) progress(DateTime from, DateTime to, [Habit? only]) {
    var done = 0;
    var total = 0;
    final end = dateOnly(to).isAfter(today) ? today : dateOnly(to);
    for (var d = dateOnly(from); !d.isAfter(end); d = addDays(d, 1)) {
      for (final h in only == null ? _habits : [only]) {
        if (!h.isScheduledOn(d)) continue;
        total++;
        if (h.isDoneOn(d)) done++;
      }
    }
    return (done: done, total: total);
  }

  int get totalCompletions =>
      _habits.fold(0, (sum, h) => sum + h.doneDays.length);

  /// Domingo da semana que contém [day].
  static DateTime weekStart(DateTime day) => addDays(day, -(day.weekday % 7));
}
