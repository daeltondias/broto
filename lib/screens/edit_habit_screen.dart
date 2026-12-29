import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/habit.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Cria um hábito, ou edita [habit] quando informado.
class EditHabitScreen extends StatefulWidget {
  const EditHabitScreen({super.key, this.habit});

  final Habit? habit;

  @override
  State<EditHabitScreen> createState() => _EditHabitScreenState();
}

class _EditHabitScreenState extends State<EditHabitScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.habit?.name);
  late final _goal = TextEditingController(text: widget.habit?.goal);
  late String _icon = widget.habit?.iconKey ?? habitIcons.keys.first;
  late int _color = widget.habit?.colorValue ?? habitColors.first;
  late final Set<int> _weekdays = {
    ...?widget.habit?.weekdays,
    if (widget.habit == null) ...[1, 2, 3, 4, 5, 6, 7],
  };
  late int? _reminder = widget.habit?.reminderMinutes;

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _pickReminder() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminder == null
          ? const TimeOfDay(hour: 8, minute: 0)
          : TimeOfDay(hour: _reminder! ~/ 60, minute: _reminder! % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _reminder = picked.hour * 60 + picked.minute);

    final granted = await AppScope.of(context).reminders.requestPermission();
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permita as notificações para receber o lembrete.'),
        ),
      );
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha pelo menos um dia da semana.')),
      );
      return;
    }
    final store = AppScope.storeOf(context);
    final habit = widget.habit;
    if (habit == null) {
      store.addHabit(
        name: _name.text.trim(),
        goal: _goal.text.trim(),
        iconKey: _icon,
        colorValue: _color,
        weekdays: {..._weekdays},
        reminderMinutes: _reminder,
      );
    } else {
      habit
        ..name = _name.text.trim()
        ..goal = _goal.text.trim()
        ..iconKey = _icon
        ..colorValue = _color
        ..weekdays = {..._weekdays}
        ..reminderMinutes = _reminder;
      store.updateHabit(habit);
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir hábito?'),
        content: const Text('Todo o histórico dele será apagado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    AppScope.storeOf(context).removeHabit(widget.habit!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final preview = Habit(
      id: 0,
      name: '',
      iconKey: _icon,
      colorValue: _color,
      createdAt: DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit == null ? 'Novo hábito' : 'Editar hábito'),
        actions: [
          if (widget.habit != null)
            IconButton(
              tooltip: 'Excluir',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      // Mantém o fim do formulário acima da barra de navegação do sistema.
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: HabitIcon(preview, size: 84)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nome do hábito',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Dê um nome ao hábito.' : null,
                ),
                TextFormField(
                  controller: _goal,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    labelText: 'Meta (opcional)',
                    hintText: 'Ex.: 30 min, 2 L, 10 páginas',
                  ),
                ),
                const SectionTitle('Ícone'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in habitIcons.entries)
                      IconButton.outlined(
                        tooltip: 'Ícone ${entry.key}',
                        isSelected: _icon == entry.key,
                        style: IconButton.styleFrom(
                          backgroundColor: _icon == entry.key
                              ? AppColors.greenBar
                              : null,
                        ),
                        icon: Icon(entry.value),
                        onPressed: () => setState(() => _icon = entry.key),
                      ),
                  ],
                ),
                const SectionTitle('Cor'),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final (i, value) in habitColors.indexed)
                      Semantics(
                        button: true,
                        selected: _color == value,
                        label: 'Cor ${i + 1}',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _color = value),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Color(value),
                            child: _color == value
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
                const SectionTitle('Repetir em'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    // Domingo primeiro, como no calendário.
                    for (final day in [7, 1, 2, 3, 4, 5, 6])
                      FilterChip(
                        label: Text(weekdayShort[day % 7]),
                        selected: _weekdays.contains(day),
                        showCheckmark: false,
                        onSelected: (on) => setState(
                          () => on ? _weekdays.add(day) : _weekdays.remove(day),
                        ),
                      ),
                  ],
                ),
                const SectionTitle('Lembrete'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.alarm),
                  title: Text(
                    _reminder == null
                        ? 'Sem lembrete'
                        : 'Avisar às ${formatMinutes(_reminder!)}',
                  ),
                  onTap: _pickReminder,
                  trailing: _reminder == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: 'Remover lembrete',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _reminder = null),
                        ),
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _save, child: const Text('Salvar')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
