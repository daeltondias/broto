// Gera as imagens do README com dados de exemplo:
// flutter test --update-goldens tool/screenshots_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:broto/data/habit_store.dart';
import 'package:broto/main.dart';
import 'package:broto/models/habit.dart';
import 'package:broto/services/reminder_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Data fixa, para as imagens não mudarem a cada execução.
final _now = DateTime(2026, 12, 18, 9);

Future<void> _loadFonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        File('$dir/$file').readAsBytes().then(ByteData.sublistView),
      );
    }
    return loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

/// Quatro hábitos com pouco mais de um mês de histórico.
String _sampleHabits() {
  final start = addDays(_now, -40);
  Habit habit(
    int id,
    String name,
    String goal,
    String icon,
    int color, {
    required bool doneToday,
    required int skipEvery,
    int? reminder,
  }) => Habit(
    id: id,
    name: name,
    goal: goal,
    iconKey: icon,
    colorValue: color,
    createdAt: start,
    reminderMinutes: reminder,
    doneDays: {
      for (var i = 1; i <= 40; i++)
        // Os últimos 12 dias completos formam a sequência atual.
        if (i <= 12 || (i + id) % skipEvery != 0) dayKey(addDays(_now, -i)),
      if (doneToday) dayKey(_now),
    },
  );

  return jsonEncode([
    for (final h in [
      habit(1, 'Yoga', '30 min', 'yoga', 0xFF7E57C2,
          doneToday: true, skipEvery: 5, reminder: 7 * 60),
      habit(2, 'Exercício', '45 min', 'fitness', 0xFFEF6C00,
          doneToday: true, skipEvery: 4, reminder: 18 * 60),
      habit(3, 'Beber água', '2,5 L', 'water', 0xFF0288D1,
          doneToday: false, skipEvery: 7),
      habit(4, 'Leitura', '1 h', 'book', 0xFF6D4C41,
          doneToday: false, skipEvery: 6, reminder: 21 * 60),
    ])
      h.toJson(),
  ]);
}

void main() {
  testWidgets('imagens do README', (tester) async {
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.runAsync(_loadFonts);
    // Fora de test/, o analisador não sabe que isto é um teste.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'habits': _sampleHabits(),
      'userName': 'Ana',
    });
    final store = HabitStore(
      await SharedPreferences.getInstance(),
      clock: () => _now,
    );
    await tester.pumpWidget(
      BrotoApp(store: store, reminders: ReminderService(store)),
    );

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../docs/screenshots/$name.png'),
      );
    }

    await capture('inicio');

    await tester.tap(find.text('Resumo'));
    await capture('resumo');

    await tester.tap(find.text('Agenda'));
    await capture('agenda');

    await tester.tap(find.text('Adicionar'));
    await capture('novo-habito');

    debugDisableShadows = true;
  });
}
