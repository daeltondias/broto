import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/habit_store.dart';
import '../models/habit.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'edit_habit_screen.dart';

const _quotes = [
  'Sua sequência mostra sua força. Mantenha-a viva!',
  'Não quebre a corrente. Continue!',
  'Pequenos passos, todo dia, viram grandes mudanças.',
  'Feito é melhor que perfeito.',
  'Toda árvore grande começou como um broto.',
  'Você não precisa ser rápido, só constante.',
  'Hoje é um ótimo dia para recomeçar.',
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting(int hour) {
    if (hour >= 5 && hour < 12) return 'Bom dia';
    if (hour >= 12 && hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.storeOf(context);
    final today = store.today;
    final habits = store.habitsOn(today);
    final week = HabitStore.weekStart(today);
    final progress = store.progress(week, today);
    final streak = store.overallStreak.current;
    final name = store.userName.isEmpty ? '' : ', ${store.userName}';
    final quote = _quotes[(today.day + today.month) % _quotes.length];

    // O cabeçalho fica fora da lista para não sair da tela ao rolar.
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.greenSoft,
                child: Icon(Icons.eco, color: AppColors.greenDark),
              ),
              const SizedBox(width: 10),
              const Text(
                'Broto',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.greenDark,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Pendências de hoje',
                icon: Badge(
                  isLabelVisible: habits.any((h) => !h.isDoneOn(today)),
                  label: Text(
                    '${habits.where((h) => !h.isDoneOn(today)).length}',
                  ),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.navy,
                  ),
                ),
                onPressed: () => _showPending(context),
              ),
              IconButton(
                tooltip: 'Buscar hábito',
                icon: const Icon(Icons.search, color: AppColors.navy),
                onPressed: () =>
                    showSearch(context: context, delegate: _HabitSearch()),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                longDate(today),
                style: const TextStyle(color: AppColors.navy),
              ),
              Text(
                '${_greeting(store.now.hour)}$name!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.greenDark,
                ),
              ),
              const SectionTitle('Hábitos de hoje'),
              if (store.habits.isEmpty)
                const EmptyHabits()
              else if (habits.isEmpty)
                const Text('Nada agendado para hoje. Aproveite o descanso!')
              else
                SizedBox(
                  height: 116,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: habits.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _HabitBubble(habits[i], today),
                  ),
                ),
              const SectionTitle('Sequência da semana'),
              Row(
                children: [
                  DonutChart(
                    done: progress.done,
                    total: progress.total,
                    center: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$streak ${streak == 1 ? 'dia' : 'dias'}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const Icon(
                          Icons.local_fire_department,
                          color: Colors.deepOrange,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Legend(
                          AppColors.green,
                          progress.done == 1
                              ? '1 concluído'
                              : '${progress.done} concluídos',
                        ),
                        const SizedBox(height: 8),
                        _Legend(
                          AppColors.red,
                          '${progress.total - progress.done} em aberto',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [AppColors.greenSoft, Color(0xFFE6E9FD)],
                  ),
                ),
                child: Text(
                  '“$quote”',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showPending(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (sheetContext) {
        final store = AppScope.storeOf(sheetContext);
        final pending = store
            .habitsOn(store.today)
            .where((h) => !h.isDoneOn(store.today))
            .toList();
        // O painel vai até o fim da tela: o conteúdo para antes da barra do
        // sistema.
        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(
                pending.isEmpty ? 'Tudo em dia!' : 'Faltam hoje',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final habit in pending)
                HabitTile(habit: habit, day: store.today),
            ],
          ),
        );
      },
    );
  }
}

class _HabitBubble extends StatelessWidget {
  const _HabitBubble(this.habit, this.day);

  final Habit habit;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final done = habit.isDoneOn(day);
    return Semantics(
      button: true,
      toggled: done,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => AppScope.storeOf(context).toggleDone(habit, day),
        child: SizedBox(
          width: 82,
          child: Column(
            children: [
              HabitIcon(
                habit,
                size: 68,
                ring: done ? AppColors.green : Colors.black12,
              ),
              const SizedBox(height: 4),
              Text(
                habit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.navy),
              ),
              Text(
                done ? 'Feito' : habit.goal,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(radius: 6, backgroundColor: color),
      const SizedBox(width: 8),
      Flexible(child: Text(text)),
    ],
  );
}

class _HabitSearch extends SearchDelegate<void> {
  _HabitSearch() : super(searchFieldLabel: 'Buscar hábito');

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        tooltip: 'Limpar',
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
  ];

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _list(context);

  @override
  Widget buildSuggestions(BuildContext context) => _list(context);

  Widget _list(BuildContext context) {
    final found = AppScope.storeOf(context).habits
        .where((h) => h.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    if (found.isEmpty) {
      return const Center(child: Text('Nenhum hábito encontrado.'));
    }
    return ListView(
      children: [
        for (final habit in found)
          ListTile(
            leading: HabitIcon(habit),
            title: Text(habit.name),
            subtitle: Text(habit.goal),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EditHabitScreen(habit: habit),
              ),
            ),
          ),
      ],
    );
  }
}
