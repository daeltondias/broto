import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme.dart';
import 'edit_habit_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';
import 'stats_screen.dart';

/// Navegação principal com a barra inferior.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  static const _addIndex = 2;

  int _index = 0;
  Timer? _midnightTimer;
  DateTime? _shownDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _midnightTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkNewDay(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkNewDay();
  }

  void _checkNewDay() {
    final store = AppScope.storeOf(context);
    if (_shownDay != store.today) store.refresh();
  }

  void _select(int index) {
    if (index == _addIndex) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const EditHabitScreen()));
      return;
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    _shownDay = AppScope.storeOf(context).today;
    return Scaffold(
      body: SafeArea(
        child: switch (_index) {
          1 => const StatsScreen(),
          3 => const ScheduleScreen(),
          4 => const ProfileScreen(),
          _ => const HomeScreen(),
        },
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.greenBar,
        indicatorColor: Colors.white,
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Resumo'),
          NavigationDestination(icon: Icon(Icons.add), label: 'Adicionar'),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
