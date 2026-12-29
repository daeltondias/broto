import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/habit.dart';
import '../screens/edit_habit_screen.dart';
import '../theme.dart';

class HabitIcon extends StatelessWidget {
  const HabitIcon(this.habit, {super.key, this.size = 48, this.ring});

  final Habit habit;
  final double size;

  /// Cor do aro externo, usado para indicar concluído.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final color = Color(habit.colorValue);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 3),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.16),
        ),
        child: Icon(
          habitIcons[habit.iconKey] ?? Icons.star,
          color: color,
          size: size * 0.45,
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.navy,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Linha de hábito com botão de concluir para o dia [day].
class HabitTile extends StatelessWidget {
  const HabitTile({super.key, required this.habit, required this.day});

  final Habit habit;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.storeOf(context);
    final done = habit.isDoneOn(day);
    final future = day.isAfter(store.today);
    final streak = store.habitStreak(habit).current;
    final details = [
      if (habit.goal.isNotEmpty) habit.goal,
      if (streak > 0)
        '$streak ${streak == 1 ? 'dia seguido' : 'dias seguidos'}',
      if (habit.reminderMinutes != null) formatMinutes(habit.reminderMinutes!),
    ].join(' · ');

    return Card(
      elevation: 0,
      color: AppColors.greenSoft,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => EditHabitScreen(habit: habit),
          ),
        ),
        leading: HabitIcon(habit),
        title: Text(
          habit.name,
          style: const TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: details.isEmpty ? null : Text(details),
        trailing: IconButton(
          tooltip: done ? 'Desmarcar ${habit.name}' : 'Concluir ${habit.name}',
          onPressed: future ? null : () => store.toggleDone(habit, day),
          iconSize: 30,
          icon: Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done
                ? AppColors.green
                : AppColors.navy.withValues(alpha: future ? 0.25 : 1),
          ),
        ),
      ),
    );
  }
}

class EmptyHabits extends StatelessWidget {
  const EmptyHabits({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.storeOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(Icons.eco, size: 64, color: AppColors.green),
          const SizedBox(height: 12),
          const Text(
            'Plante seu primeiro hábito.\nToque em "Adicionar" para começar.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: store.addSampleHabits,
            child: const Text('Usar hábitos de exemplo'),
          ),
        ],
      ),
    );
  }
}

/// Rosca de concluídos (verde) x não concluídos (vermelho).
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.done,
    required this.total,
    required this.center,
  });

  final int done;
  final int total;
  final Widget center;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$done de $total concluídos',
    child: SizedBox(
      width: 150,
      height: 150,
      child: CustomPaint(
        painter: _DonutPainter(total == 0 ? null : done / total),
        child: Center(child: center),
      ),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.fraction);

  final double? fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    paint.color = fraction == null ? AppColors.greenSoft : AppColors.red;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    if (fraction != null && fraction! > 0) {
      paint.color = AppColors.green;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction!, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.fraction != fraction;
}
