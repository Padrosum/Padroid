import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:droiddesk/models/linux_interface.dart';
import 'package:droiddesk/screens/setup/setup_progress.dart';
import 'package:droiddesk/state/app_state.dart';
import 'package:droiddesk/theme/droid_theme.dart';
import 'package:droiddesk/widgets/interface_choice.dart';

/// Kurulumdan sonra: ikinci arayüzü ekler ya da kurulular arasında geçiş yapar.
class InterfaceScreen extends StatefulWidget {
  const InterfaceScreen({super.key});

  @override
  State<InterfaceScreen> createState() => _InterfaceScreenState();
}

class _InterfaceScreenState extends State<InterfaceScreen> {
  late LinuxInterface _choice = context.read<AppState>().activeInterface;

  Future<void> _apply(AppState state) async {
    if (state.installedInterfaces.contains(_choice.id)) {
      final ok = await state.activateInterface(_choice);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arayüz değiştirilemedi')),
        );
      }
      return;
    }
    state.selectInterface(_choice);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SetupProgressScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final installed = state.installedInterfaces.contains(_choice.id);
    final current = _choice == state.activeInterface;
    return Scaffold(
      appBar: AppBar(title: const Text('Arayüz')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            InterfaceChoice(
              selected: _choice,
              onChanged: (value) => setState(() => _choice = value),
              rooted: state.hasRoot,
              installed: state.installedInterfaces,
            ),
            const SizedBox(height: 20),
            if (state.isRunning)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'Önce açık olan Linux’u durdur.',
                  style: DroidTheme.bodySm.copyWith(color: DroidTheme.warning),
                ),
              ),
            ElevatedButton(
              onPressed: state.isRunning || current
                  ? null
                  : () => _apply(state),
              child: Text(
                current
                    ? 'Şu an kullanılıyor'
                    : installed
                    ? 'Buna geç'
                    : '${_choice.title} kur',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
