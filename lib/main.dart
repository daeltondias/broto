import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'data/habit_store.dart';
import 'screens/shell.dart';
import 'services/reminder_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = HabitStore(await SharedPreferences.getInstance());
  final reminders = ReminderService(store);
  runApp(BrotoApp(store: store, reminders: reminders));
  // Depois do runApp: uma falha nas notificações não pode travar a abertura.
  unawaited(reminders.init());
}

class BrotoApp extends StatelessWidget {
  const BrotoApp({super.key, required this.store, required this.reminders});

  final HabitStore store;
  final ReminderService reminders;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      reminders: reminders,
      child: MaterialApp(
        title: 'Broto',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Em telas largas (web) o app fica centralizado, com cara de celular.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          // Barra de navegação do Android na mesma cor do menu do app.
          value: const SystemUiOverlayStyle(
            systemNavigationBarColor: AppColors.greenBar,
            systemNavigationBarDividerColor: AppColors.greenBar,
            systemNavigationBarIconBrightness: Brightness.dark,
            // No Android 15+ a barra é transparente e mostra o verde do menu;
            // sem isto o sistema põe um véu escuro por cima dele.
            systemNavigationBarContrastEnforced: false,
          ),
          child: ColoredBox(
            color: AppColors.greenSoft,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ClipRect(child: child),
              ),
            ),
          ),
        ),
        home: const Shell(),
      ),
    );
  }
}
