import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../l10n/nava_strings.dart';
import '../l10n/admin_strings.dart';
import 'admin_screen.dart';
import '../widgets/app_logo.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final adminStrings = AdminStrings.of(context);
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(strings.get('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const AppLogo(size: 58, radius: 17),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('NAVA', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                        Text(strings.get('about_note'), style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),
          Card(
            child: ListTile(
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: Text(adminStrings.get('admin_panel'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(adminStrings.get('admin_sign_in_note')),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AdminScreen()),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _SettingsHeading(title: strings.get('language')),
          Card(
            child: Column(
              children: [
                _LanguageTile(
                  title: 'پښتو',
                  subtitle: 'Pashto',
                  selected: language == 'ps',
                  onTap: () => controller.setLocale(const Locale('ps')),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _LanguageTile(
                  title: 'دری',
                  subtitle: 'Persian / Dari',
                  selected: language == 'fa',
                  onTap: () => controller.setLocale(const Locale('fa')),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _LanguageTile(
                  title: 'English',
                  subtitle: 'English',
                  selected: language == 'en',
                  onTap: () => controller.setLocale(const Locale('en')),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _LanguageTile(
                  title: 'العربية',
                  subtitle: 'Arabic',
                  selected: language == 'ar',
                  onTap: () => controller.setLocale(const Locale('ar')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SettingsHeading(title: strings.get('theme')),
          Card(
            child: Column(
              children: [
                _ThemeTile(
                  title: strings.get('system'),
                  icon: Icons.settings_brightness_outlined,
                  selected: controller.themeMode == ThemeMode.system,
                  onTap: () => controller.setThemeMode(ThemeMode.system),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _ThemeTile(
                  title: strings.get('light'),
                  icon: Icons.light_mode_outlined,
                  selected: controller.themeMode == ThemeMode.light,
                  onTap: () => controller.setThemeMode(ThemeMode.light),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _ThemeTile(
                  title: strings.get('dark'),
                  icon: Icons.dark_mode_outlined,
                  selected: controller.themeMode == ThemeMode.dark,
                  onTap: () => controller.setThemeMode(ThemeMode.dark),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SettingsHeading(title: strings.get('notifications')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_none_rounded),
              title: Text(strings.get('notifications')),
              subtitle: Text(strings.get('notifications_note')),
            ),
          ),
          const SizedBox(height: 18),
          _SettingsHeading(title: strings.get('about')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('NAVA'),
              subtitle: Text(strings.get('about_note')),
              trailing: const Text('0.7.2', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsHeading extends StatelessWidget {
  const _SettingsHeading({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 9),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
        ),
      );
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: selected ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary) : null,
      );
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Icon(icon),
        title: Text(title),
        trailing: selected ? Icon(Icons.radio_button_checked, color: Theme.of(context).colorScheme.primary) : const Icon(Icons.radio_button_off),
      );
}
