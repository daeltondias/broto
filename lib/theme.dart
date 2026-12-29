import 'package:material_ui/material_ui.dart';

class AppColors {
  static const green = Color(0xFF5DBB3F);
  static const greenDark = Color(0xFF2F7D32);
  static const greenSoft = Color(0xFFE3F4D7);
  static const greenBar = Color(0xFFBFE6A8);
  static const navy = Color(0xFF27307A);
  static const red = Color(0xFFE5484D);
  static const lilac = Color(0xFFA9B4F8);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.green)
      .copyWith(primary: AppColors.greenDark, surface: Colors.white);

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.navy,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
    ),
  );
}

/// Ícones disponíveis para um hábito.
const habitIcons = <String, IconData>{
  'yoga': Icons.self_improvement,
  'fitness': Icons.fitness_center,
  'water': Icons.water_drop,
  'book': Icons.menu_book,
  'run': Icons.directions_run,
  'bike': Icons.directions_bike,
  'sleep': Icons.bedtime,
  'food': Icons.restaurant,
  'meds': Icons.medication,
  'study': Icons.school,
  'code': Icons.code,
  'music': Icons.music_note,
  'money': Icons.savings,
  'clean': Icons.cleaning_services,
  'sun': Icons.wb_sunny,
  'star': Icons.star,
};

const habitColors = <int>[
  0xFF5DBB3F,
  0xFF00897B,
  0xFF0288D1,
  0xFF3949AB,
  0xFF7E57C2,
  0xFFD81B60,
  0xFFE53935,
  0xFFEF6C00,
  0xFF6D4C41,
];

const monthNames = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

/// Abreviações indexadas por `DateTime.weekday % 7` (0 = domingo).
const weekdayShort = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

String longDate(DateTime d) =>
    '${d.day} de ${monthNames[d.month - 1].toLowerCase()} de ${d.year}';

String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';
