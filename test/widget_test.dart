import 'package:broto/data/habit_store.dart';
import 'package:broto/main.dart';
import 'package:broto/services/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('formulário e painel ficam acima da barra do sistema', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    const barTop = 850 - 48;

    SharedPreferences.setMockInitialValues({});
    final store = HabitStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      BrotoApp(store: store, reminders: ReminderService(store)),
    );

    await tester.tap(find.byTooltip('Pendências de hoje'));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Tudo em dia!')).dy,
      lessThanOrEqualTo(barTop),
    );
    await tester.tapAt(const Offset(200, 50));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(FilledButton)).dy,
      lessThanOrEqualTo(barTop),
    );
  });

  testWidgets('cria um hábito, conclui e navega pelas abas', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final store = HabitStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      BrotoApp(store: store, reminders: ReminderService(store)),
    );

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Meditar');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(store.habits.single.name, 'Meditar');

    await tester.tap(find.text('Meditar'));
    await tester.pumpAndSettle();
    expect(store.habits.single.isDoneOn(store.today), isTrue);

    for (final tab in ['Resumo', 'Agenda', 'Perfil', 'Início']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }

    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    for (final mode in ['Diário', 'Semanal', 'Mensal']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: mode);
    }
  });
}
