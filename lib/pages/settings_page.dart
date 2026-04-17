import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sumobot_app/providers/settings_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  final Color neonOrange = const Color(0xFFFF5F1F);

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text('SETTINGS', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 14, letterSpacing: 1),),
          iconTheme: IconThemeData(color: neonOrange),
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildNeonSwitchTile(
                  title: "ENABLE MACROS",
                  subtitle: "SHOW MACRO BUTTONS",
                  value: settings.enableMacros,
                  onChanged: (bool value) => context.read<SettingsProvider>().toggleMacros(value),
                ),
                const SizedBox(height: 24),
                _buildNeonSwitchTile(
                  title: "SPEED CONTROLS",
                  subtitle: "SHOW BASE SPEED SLIDER",
                  value: settings.enableSpeedControls,
                  onChanged: (bool value) => context.read<SettingsProvider>().toggleSpeedControls(value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNeonSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value ? neonOrange.withValues(alpha: 0.8) : Colors.transparent,
          width: 2,
        ),
        boxShadow: value ? [BoxShadow(color: neonOrange.withValues(alpha: 0.3), blurRadius: 20, spreadRadius: 2)] : [],
      ),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        title: Text(title, style: TextStyle(color: value ? neonOrange : Colors.white, fontSize: 12, letterSpacing: 1.5)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 8, height: 1.8)),
        ),
        value: value,
        activeTrackColor: neonOrange,
        inactiveThumbColor: Colors.grey,
        inactiveTrackColor: Colors.white24,
        onChanged: onChanged,
      ),
    );
  }
}