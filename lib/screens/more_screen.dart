import 'dart:async';

import 'package:flutter/material.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_controller.dart';
import '../l10n/nava_strings.dart';
import '../services/notification_service.dart';
import '../widgets/app_logo.dart';
import 'settings_screen.dart';
import 'prayer_times_screen.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _notificationsEnabled = false;
  bool _notificationLoading = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final enabled = NotificationService.isAvailable && await NotificationService.isNewsNotificationsEnabled();
    if (mounted) setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _setNotifications(bool enabled) async {
    if (_notificationLoading) return;
    setState(() => _notificationLoading = true);
    final s = NavaStrings.of(context);
    var success = false;
    try {
      success = enabled
          ? await NotificationService.enableNewsNotifications()
          : await NotificationService.disableNewsNotifications();
    } catch (_) {
      success = false;
    }
    if (!mounted) return;
    setState(() {
      _notificationLoading = false;
      if (success) _notificationsEnabled = enabled;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.get(success
            ? (enabled ? 'notifications_device_enabled' : 'notifications_disabled')
            : 'notifications_enable_error')),
      ),
    );
  }

  Future<void> _openLink(BuildContext context, String value) async {
    final uri = Uri.parse(value);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(NavaStrings.of(context).get('social_error'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = NavaStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.get('more')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(child: Icon(Icons.auto_awesome_rounded, color: theme.colorScheme.primary)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF10152F), Color(0xFF283D80)],
                ),
              ),
              child: Row(
                children: [
                  const AppLogo(size: 58, radius: 18),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('NAVA', style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 2,
                        )),
                        const SizedBox(height: 6),
                        Text(s.get('more_intro'), style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88), height: 1.5,
                        )),
                      ],
                    ),
                  ),
                  const Icon(Icons.auto_awesome_rounded, color: Color(0xFF9AA8FF), size: 25),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PrayerTimesScreen()),
              ),
              child: Ink(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight, end: Alignment.bottomLeft,
                    colors: [Color(0xFF17254A), Color(0xFF344C91), Color(0xFF147D80)],
                  ),
                ),
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  Container(
                    width: 54, height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const Icon(Icons.mosque_rounded, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.get('prayer_times'), style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(s.get('prayer_times_subtitle'), style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.86), height: 1.4)),
                    ],
                  )),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 17),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 10),
          Card(
            child: ExpansionTile(
              leading: const _MoreIcon(icon: Icons.info_outline_rounded),
              title: Text(s.get('about_us'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(s.get('about_us_subtitle')),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(s.get('about_us_body'), style: const TextStyle(height: 1.7)),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: () => showAboutDialog(
                      context: context,
                      applicationName: 'NAVA',
                      applicationVersion: '0.7.6',
                      applicationLegalese: s.get('creator_line'),
                      children: [Text(s.get('about_us_body'))],
                    ),
                    icon: const Icon(Icons.person_outline),
                    label: Text(s.get('creator_line')),
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: ExpansionTile(
              leading: const _MoreIcon(icon: Icons.contact_support_outlined),
              title: Text(s.get('contact_us'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(s.get('contact_subtitle')),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(s.get('contact_invitation'), style: const TextStyle(height: 1.6)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openLink(
                      context,
                      'https://wa.me/93794180038?text=${Uri.encodeComponent(s.get('contact_message'))}',
                    ),
                    icon: const Icon(Icons.chat_rounded),
                    label: Text('WhatsApp  0794180038'),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openLink(context, 'https://x.com/Ha_afghan123'),
                    icon: const Icon(Icons.alternate_email_rounded),
                    label: const Text('X  @Ha_afghan123'),
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: ExpansionTile(
              leading: const _MoreIcon(icon: Icons.public_rounded),
              title: Text(s.get('world_clock'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(s.get('world_clock_subtitle')),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(s.get('world_clock_note'), style: const TextStyle(height: 1.6)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const WorldClockScreen()),
                    ),
                    icon: const Icon(Icons.schedule_rounded),
                    label: Text(s.get('open_world_clock')),
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: ListTile(
              leading: const _MoreIcon(icon: Icons.settings_outlined),
              title: Text(s.get('settings'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(s.get('settings')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(controller: widget.controller),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const _MoreIcon(icon: Icons.share_outlined),
              title: Text(s.get('share_app')),
              subtitle: Text('NAVA'),
              trailing: const Icon(Icons.ios_share_rounded),
              onTap: () { SharePlus.instance.share(ShareParams(text: 'NAVA')); },
            ),
          ),
          Card(
            child: ListTile(
              leading: const _MoreIcon(icon: Icons.notifications_active_outlined),
              title: Text(s.get('notifications')),
              subtitle: Text(
                NotificationService.isAvailable
                    ? s.get('notifications_device_ready')
                    : s.get('notifications_setup_required'),
              ),
              trailing: _notificationLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Switch(
                      value: _notificationsEnabled,
                      onChanged: NotificationService.isAvailable
                          ? _setNotifications
                          : null,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class WorldClockScreen extends StatefulWidget {
  const WorldClockScreen({super.key});

  @override
  State<WorldClockScreen> createState() => _WorldClockScreenState();
}

class _WorldClockScreenState extends State<WorldClockScreen> {
  static const _cities = <(String, String, String)>[
    ('Kabul', 'کابل', 'Asia/Kabul'),
    ('Dushanbe', 'دوشنبه', 'Asia/Dushanbe'),
    ('Islamabad', 'اسلام‌آباد', 'Asia/Karachi'),
    ('Dubai', 'دبي', 'Asia/Dubai'),
    ('Istanbul', 'استانبول', 'Europe/Istanbul'),
    ('London', 'لندن', 'Europe/London'),
    ('New York', 'نیویارک', 'America/New_York'),
    ('Tokyo', 'توکیو', 'Asia/Tokyo'),
  ];

  late final Timer _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    tzdata.initializeTimeZones();
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  String _format(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    final second = value.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = NavaStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.get('world_clock'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.phone_android_rounded)),
              title: Text(s.get('your_local_time')),
              subtitle: Text('${_now.timeZoneName} · UTC${_now.timeZoneOffset.isNegative ? '-' : '+'}${_now.timeZoneOffset.inHours.abs()}'),
              trailing: Text(_format(_now), style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900, fontFeatures: const [],
              )),
            ),
          ),
          const SizedBox(height: 8),
          for (final city in _cities)
            Card(
              child: Builder(builder: (context) {
                final location = tz.getLocation(city.$3);
                final cityNow = tz.TZDateTime.from(_now.toUtc(), location);
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.location_city_rounded)),
                  title: Text(Localizations.localeOf(context).languageCode == 'ps' ? city.$2 : city.$1),
                  subtitle: Text('${city.$3} · ${_date(cityNow)}'),
                  trailing: Text(_format(cityNow), style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  )),
                );
              }),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(s.get('world_clock_data_note'), style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}


class _MoreIcon extends StatelessWidget {
  const _MoreIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}
