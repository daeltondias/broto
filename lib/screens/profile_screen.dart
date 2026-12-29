import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  TextEditingController? _name;

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  Future<void> _testNotification() async {
    final messenger = ScaffoldMessenger.of(context);
    final sent = await AppScope.of(context).reminders.showTest();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Notificação enviada.'
              : 'Não foi possível notificar. Verifique a permissão.',
        ),
      ),
    );
  }

  Future<void> _clear() async {
    final store = AppScope.storeOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apagar todos os hábitos?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirmed == true) store.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.storeOf(context);
    final name = _name ??= TextEditingController(text: store.userName);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Center(
          child: CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.greenSoft,
            child: Icon(Icons.person, size: 44, color: AppColors.greenDark),
          ),
        ),
        const SectionTitle('Como podemos te chamar?'),
        TextField(
          controller: name,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Seu nome'),
          onChanged: store.setUserName,
        ),
        const SectionTitle('Notificações'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Lembretes dos hábitos'),
          subtitle: const Text(
            kIsWeb
                ? 'No navegador, só funcionam com o app aberto.'
                : 'O Android pode atrasar o aviso em alguns minutos.',
          ),
          value: store.remindersEnabled,
          onChanged: (value) async {
            final reminders = AppScope.of(context).reminders;
            store.setRemindersEnabled(value);
            if (value) await reminders.requestPermission();
          },
        ),
        OutlinedButton.icon(
          onPressed: _testNotification,
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('Testar notificação'),
        ),
        const SectionTitle('Dados'),
        const Text('Seus hábitos ficam salvos somente neste aparelho.'),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: store.habits.isEmpty ? null : _clear,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Apagar todos os hábitos'),
          style: TextButton.styleFrom(foregroundColor: AppColors.red),
        ),
      ],
    );
  }
}
