import 'package:broto/data/habit_store.dart';
import 'package:broto/models/habit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;
  late HabitStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 3, 2, 9); // segunda-feira
    store = HabitStore(prefs, clock: () => now);
  });

  Habit add({Set<int>? weekdays}) => store.addHabit(
    name: 'Leitura',
    iconKey: 'book',
    colorValue: 0xFF000000,
    weekdays: weekdays,
  );

  test('sequência cresce a cada dia concluído e quebra ao falhar', () {
    final habit = add();
    store.toggleDone(habit, store.today);
    now = DateTime(2026, 3, 3, 9);
    expect(store.overallStreak.current, 1, reason: 'hoje ainda não quebra');
    store.toggleDone(habit, store.today);
    expect(store.overallStreak.current, 2);

    now = DateTime(2026, 3, 5, 9); // pulou o dia 4
    expect(store.overallStreak.current, 0);
    expect(store.overallStreak.best, 2);
    expect(store.statusOn(DateTime(2026, 3, 4)), DayStatus.missed);
  });

  test('dias fora da agenda não quebram a sequência', () {
    final habit = add(weekdays: {DateTime.monday, DateTime.wednesday});
    store.toggleDone(habit, store.today);
    now = DateTime(2026, 3, 4, 9);
    store.toggleDone(habit, store.today);
    expect(store.habitStreak(habit).current, 2);
    expect(store.statusOn(DateTime(2026, 3, 3)), DayStatus.none);
  });

  test('não marca futuro nem dia anterior à criação', () {
    final habit = add();
    store.toggleDone(habit, DateTime(2026, 3, 3));
    store.toggleDone(habit, DateTime(2026, 3, 1));
    expect(habit.doneDays, isEmpty);
  });

  test('status parcial e completo do dia', () {
    final a = add();
    final b = add();
    expect(store.statusOn(store.today), DayStatus.pending);
    store.toggleDone(a, store.today);
    expect(store.statusOn(store.today), DayStatus.partial);
    store.toggleDone(b, store.today);
    expect(store.statusOn(store.today), DayStatus.complete);
  });

  test('dados sobrevivem ao reabrir o app', () {
    final habit = add(weekdays: {1, 5});
    store.toggleDone(habit, store.today);
    store.setUserName('Ana');

    final reopened = HabitStore(prefs, clock: () => now);
    expect(reopened.userName, 'Ana');
    expect(reopened.habits.single.weekdays, {1, 5});
    expect(reopened.habits.single.isDoneOn(now), isTrue);
  });

  test('semana começa no domingo', () {
    expect(HabitStore.weekStart(DateTime(2026, 3, 2)), DateTime(2026, 3, 1));
    expect(HabitStore.weekStart(DateTime(2026, 3, 1)), DateTime(2026, 3, 1));
  });
}
