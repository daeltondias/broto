import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/habit.dart';
import '../theme.dart';
import '../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.storeOf(context);
    final today = store.today;
    final from = addDays(today, -29);
    final streak = store.overallStreak;
    final month = store.progress(from, today);
    final rate = month.total == 0
        ? 0
        : (month.done * 100 / month.total).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const SectionTitle('Seu resumo'),
        Row(
          children: [
            _Metric('Sequência atual', '${streak.current}'),
            const SizedBox(width: 10),
            _Metric('Recorde', '${streak.best}'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _Metric('Últimos 30 dias', '$rate%'),
            const SizedBox(width: 10),
            _Metric('Conclusões', '${store.totalCompletions}'),
          ],
        ),
        const SectionTitle('Por hábito (últimos 30 dias)'),
        if (store.habits.isEmpty) const EmptyHabits(),
        for (final habit in store.habits)
          Builder(
            builder: (_) {
              final p = store.progress(from, today, habit);
              final s = store.habitStreak(habit);
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    HabitIcon(habit),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: p.total == 0 ? 0 : p.done / p.total,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                            color: Color(habit.colorValue),
                            backgroundColor: AppColors.greenSoft,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${p.done}/${p.total} · sequência ${s.current}'
                            ' · recorde ${s.best}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.greenSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}
