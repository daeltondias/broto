/// Chave estável de um dia (`aaaa-mm-dd`), usada para registrar conclusões.
String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Remove a hora de uma data.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Soma dias pelo calendário (não sofre com horário de verão).
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.createdAt,
    this.goal = '',
    Set<int>? weekdays,
    this.reminderMinutes,
    Set<String>? doneDays,
  }) : weekdays = weekdays ?? {1, 2, 3, 4, 5, 6, 7},
       doneDays = doneDays ?? {};

  /// Inteiro sequencial; também serve de base para o id das notificações.
  final int id;
  String name;
  String goal;
  String iconKey;
  int colorValue;
  final DateTime createdAt;

  /// Dias em que o hábito vale, no padrão de [DateTime.weekday] (1 = segunda).
  Set<int> weekdays;

  /// Minutos desde a meia-noite, ou `null` se não há lembrete.
  int? reminderMinutes;

  final Set<String> doneDays;

  bool isScheduledOn(DateTime day) =>
      !dateOnly(day).isBefore(dateOnly(createdAt)) &&
      weekdays.contains(day.weekday);

  bool isDoneOn(DateTime day) => doneDays.contains(dayKey(day));

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'goal': goal,
    'icon': iconKey,
    'color': colorValue,
    'createdAt': dayKey(createdAt),
    'weekdays': weekdays.toList()..sort(),
    'reminder': reminderMinutes,
    'done': doneDays.toList()..sort(),
  };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
    id: json['id'] as int,
    name: json['name'] as String,
    goal: json['goal'] as String? ?? '',
    iconKey: json['icon'] as String? ?? 'star',
    colorValue: json['color'] as int? ?? 0xFF4CAF50,
    createdAt: DateTime.parse(json['createdAt'] as String),
    weekdays: (json['weekdays'] as List?)?.cast<int>().toSet(),
    reminderMinutes: json['reminder'] as int?,
    doneDays: (json['done'] as List?)?.cast<String>().toSet(),
  );
}
