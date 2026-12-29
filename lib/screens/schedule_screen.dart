import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/habit_store.dart';
import '../models/habit.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum CalendarMode { daily, weekly, monthly }

/// Calendário de progresso e checklist do dia selecionado.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  CalendarMode _mode = CalendarMode.monthly;

  /// `null` enquanto acompanha o dia de hoje.
  DateTime? _picked;

  void _move(DateTime selected, int step) {
    setState(() {
      _picked = switch (_mode) {
        CalendarMode.daily => addDays(selected, step),
        CalendarMode.weekly => addDays(selected, step * 7),
        CalendarMode.monthly => _shiftMonth(selected, step),
      };
    });
  }

  DateTime _shiftMonth(DateTime d, int step) {
    final lastDay = DateTime(d.year, d.month + step + 1, 0).day;
    return DateTime(d.year, d.month + step, d.day > lastDay ? lastDay : d.day);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.storeOf(context);
    final selected = _picked ?? store.today;
    final habits = store.habitsOn(selected);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        SegmentedButton<CalendarMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: CalendarMode.daily, label: Text('Diário')),
            ButtonSegment(value: CalendarMode.weekly, label: Text('Semanal')),
            ButtonSegment(value: CalendarMode.monthly, label: Text('Mensal')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                _mode == CalendarMode.daily
                    ? longDate(selected)
                    : '${monthNames[selected.month - 1]} ${selected.year}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ),
            if (selected != store.today)
              TextButton(
                onPressed: () => setState(() => _picked = null),
                child: const Text('Hoje'),
              ),
            IconButton(
              tooltip: 'Anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _move(selected, -1),
            ),
            IconButton(
              tooltip: 'Próximo',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _move(selected, 1),
            ),
          ],
        ),
        if (_mode != CalendarMode.daily) _buildGrid(store, selected),
        const SectionTitle('Tarefas do dia'),
        if (store.habits.isEmpty)
          const EmptyHabits()
        else if (habits.isEmpty)
          const Text('Nenhum hábito agendado para este dia.')
        else
          for (final habit in habits) HabitTile(habit: habit, day: selected),
      ],
    );
  }

  Widget _buildGrid(HabitStore store, DateTime selected) {
    final List<DateTime> days;
    if (_mode == CalendarMode.weekly) {
      final start = HabitStore.weekStart(selected);
      days = [for (var i = 0; i < 7; i++) addDays(start, i)];
    } else {
      final first = DateTime(selected.year, selected.month);
      final last = DateTime(selected.year, selected.month + 1, 0);
      final start = HabitStore.weekStart(first);
      final end = addDays(HabitStore.weekStart(last), 6);
      days = [for (var d = start; !d.isAfter(end); d = addDays(d, 1)) d];
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.greenSoft.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (final label in weekdayShort)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < days.length; row += 7)
            Row(
              children: [
                for (final day in days.sublist(row, row + 7))
                  Expanded(
                    child: _DayCell(
                      day: day,
                      status: store.statusOn(day),
                      selected: day == selected,
                      isToday: day == store.today,
                      dimmed:
                          _mode == CalendarMode.monthly &&
                          day.month != selected.month,
                      onTap: () => setState(() => _picked = day),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.status,
    required this.selected,
    required this.isToday,
    required this.dimmed,
    required this.onTap,
  });

  final DateTime day;
  final DayStatus status;
  final bool selected;
  final bool isToday;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, label) = switch (status) {
      DayStatus.complete => (AppColors.green, Colors.white, 'completo'),
      DayStatus.partial => (AppColors.greenBar, AppColors.navy, 'parcial'),
      DayStatus.missed => (AppColors.red, Colors.white, 'não concluído'),
      DayStatus.pending ||
      DayStatus.none => (Colors.transparent, AppColors.navy, ''),
    };

    return Semantics(
      button: true,
      selected: selected,
      label: '${longDate(day)} $label',
      excludeSemantics: true,
      child: Opacity(
        opacity: dimmed ? 0.35 : 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              margin: const EdgeInsets.all(3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: background,
                border: selected
                    ? Border.all(color: AppColors.navy, width: 2.5)
                    : isToday
                    ? Border.all(color: AppColors.greenDark, width: 1.5)
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  color: foreground,
                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
