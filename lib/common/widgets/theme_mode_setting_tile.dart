import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/controllers/theme_controller.dart';
import 'package:provider/provider.dart';

class ThemeModeSettingTile extends StatelessWidget {
  const ThemeModeSettingTile({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeController>().themeMode;
    return ListTile(
      leading: const Icon(Icons.brightness_6_outlined),
      title: const Text('Appearance'),
      subtitle: Text('Theme: ${_label(mode)}'),
      onTap: () async {
        final selectedMode = await showModalBottomSheet<ThemeMode>(
          context: context,
          builder:
              (sheetContext) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children:
                      ThemeMode.values.map((option) {
                        return ListTile(
                          leading: Icon(_icon(option)),
                          title: Text(_label(option)),
                          trailing:
                              mode == option ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.pop(sheetContext, option),
                        );
                      }).toList(),
                ),
              ),
        );
        if (selectedMode == null || !context.mounted) return;
        final saved = await context.read<ThemeController>().setThemeMode(
          selectedMode,
        );
        if (!saved && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save the theme preference.'),
            ),
          );
        }
      },
    );
  }

  String _label(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'System default',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  IconData _icon(ThemeMode mode) => switch (mode) {
    ThemeMode.system => Icons.settings_brightness,
    ThemeMode.light => Icons.light_mode,
    ThemeMode.dark => Icons.dark_mode,
  };
}
