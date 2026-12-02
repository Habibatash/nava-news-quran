import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../l10n/nava_strings.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  static const _api = 'https://api.aladhan.com/v1';
  static const _cities = <(String, String, String)>[
    ('Kabul', 'Afghanistan', 'کابل'),
    ('Kandahar', 'Afghanistan', 'کندهار'),
    ('Herat', 'Afghanistan', 'هرات'),
    ('Mazar-i-Sharif', 'Afghanistan', 'مزارشریف'),
    ('Jalalabad', 'Afghanistan', 'جلال‌آباد'),
    ('Ghazni', 'Afghanistan', 'غزني'),
    ('Kunduz', 'Afghanistan', 'کندز'),
    ('Lashkar Gah', 'Afghanistan', 'لښکرګاه'),
    ('Peshawar', 'Pakistan', 'پېښور'),
    ('Islamabad', 'Pakistan', 'اسلام‌آباد'),
    ('Dubai', 'United Arab Emirates', 'دوبۍ'),
    ('Mecca', 'Saudi Arabia', 'مکه'),
  ];

  DateTime _date = DateTime.now();
  int _hijriYear = DateTime.now().year - 578;
  String _city = 'Kabul';
  String _country = 'Afghanistan';
  String _placeLabel = 'کابل';
  double? _latitude;
  double? _longitude;
  bool _gpsLocation = false;
  bool _loading = true;
  bool _ramadanLoading = false;
  String? _error;
  Map<String, dynamic>? _timings;
  List<Map<String, dynamic>> _ramadan = const [];

  @override
  void initState() {
    super.initState();
    _useGps();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) throw Exception('Prayer service HTTP ${response.statusCode}');
    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['code'] != 200 || decoded['data'] == null) {
      throw Exception('Invalid prayer service response');
    }
    return Map<String, dynamic>.from(decoded['data'] as Map);
  }

  Uri _dayUri() {
    final date = '${_date.day}-${_date.month}-${_date.year}';
    if (_gpsLocation && _latitude != null && _longitude != null) {
      return Uri.parse('$_api/timings/$date').replace(queryParameters: {
        'latitude': _latitude.toString(),
        'longitude': _longitude.toString(),
        'method': '1', 'school': '1',
      });
    }
    return Uri.parse('$_api/timingsByCity/$date').replace(queryParameters: {
      'city': _city, 'country': _country, 'method': '1', 'school': '1',
    });
  }

  Future<void> _loadDay() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _getJson(_dayUri());
      if (!mounted) return;

      setState(() {
        _timings = Map<String, dynamic>.from(data['timings'] as Map);
        final date = data['date'] as Map?;
        final hijri = date?['hijri'] as Map?;
        _hijriYear = int.tryParse(hijri?['year']?.toString() ?? '') ?? _hijriYear;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = NavaStrings.of(context).get('prayer_load_error'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _useGps() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('GPS disabled');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) throw Exception('GPS permission denied');
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      final uri = Uri.parse('$_api/timings/${_date.day}-${_date.month}-${_date.year}')
          .replace(queryParameters: {
        'latitude': position.latitude.toString(),
        'longitude': position.longitude.toString(),
        'method': '1', 'school': '1',
      });
      final data = await _getJson(uri);
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _gpsLocation = true;

        _timings = Map<String, dynamic>.from(data['timings'] as Map);
        final date = data['date'] as Map?;
        final hijri = date?['hijri'] as Map?;
        _hijriYear = int.tryParse(hijri?['year']?.toString() ?? '') ?? _hijriYear;
        _placeLabel = NavaStrings.of(context).get('current_location');
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(NavaStrings.of(context).get('location_error'))),
        );
        await _loadDay();
      }
    }
  }

  Future<void> _chooseCity() async {
    final s = NavaStrings.of(context);
    final choice = await showModalBottomSheet<(String, String, String)>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(s.get('choose_city'), style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final city in _cities)
              ListTile(
                leading: const Icon(Icons.location_city_rounded),
                title: Text(Localizations.localeOf(context).languageCode == 'ps' ? city.$3 : city.$1),
                subtitle: Text('${city.$1}, ${city.$2}'),
                onTap: () => Navigator.pop(context, city),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    setState(() {
      _city = choice.$1;
      _country = choice.$2;
      _placeLabel = choice.$3;
      _gpsLocation = false;
    });
    await _loadDay();
  }

  Future<void> _loadRamadan() async {
    setState(() => _ramadanLoading = true);
    try {
      final uri = _gpsLocation && _latitude != null && _longitude != null
          ? Uri.parse('$_api/hijriCalendar/$_hijriYear/9').replace(queryParameters: {
              'latitude': _latitude.toString(),
              'longitude': _longitude.toString(),
              'method': '1', 'school': '1',
            })
          : Uri.parse('$_api/hijriCalendarByCity/$_hijriYear/9').replace(queryParameters: {
              'city': _city, 'country': _country, 'method': '1', 'school': '1',
            });
      final data = await _getJson(uri);
      final days = (data['data'] as List<dynamic>? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList(growable: false);
      if (!mounted) return;
      setState(() => _ramadan = days);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(NavaStrings.of(context).get('ramadan_load_error'))),
      );
    } finally {
      if (mounted) setState(() => _ramadanLoading = false);
    }
  }

  String _time(dynamic value) {
    final text = (value ?? '--:--').toString();
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  @override
  Widget build(BuildContext context) {
    final s = NavaStrings.of(context);
    final theme = Theme.of(context);
    final rows = <(String, String, IconData)>[
      ('Fajr', s.get('fajr'), Icons.nights_stay_rounded),
      ('Sunrise', s.get('sunrise'), Icons.wb_twilight_rounded),
      ('Dhuhr', s.get('dhuhr'), Icons.wb_sunny_rounded),
      ('Asr', s.get('asr'), Icons.sunny_snowing),
      ('Maghrib', s.get('maghrib'), Icons.wb_twilight_rounded),
      ('Isha', s.get('isha'), Icons.nightlight_round),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(s.get('prayer_times')),
        actions: [
          IconButton(onPressed: _useGps, tooltip: s.get('use_gps'), icon: const Icon(Icons.my_location_rounded)),
          IconButton(onPressed: _chooseCity, tooltip: s.get('choose_city'), icon: const Icon(Icons.location_city_rounded)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            gradient: const LinearGradient(
              begin: Alignment.topRight, end: Alignment.bottomLeft,
              colors: [Color(0xFF111B3B), Color(0xFF334B91), Color(0xFF087D78)],
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.mosque_rounded, color: Colors.white, size: 26),
              const SizedBox(width: 9),
              Expanded(child: Text(_placeLabel, style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white, fontWeight: FontWeight.w900))),
              Text('${_date.day}/${_date.month}/${_date.year}', style: const TextStyle(color: Colors.white70)),
            ]),
            const SizedBox(height: 10),
            Text(s.get('prayer_method_note'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 13),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () { setState(() => _date = _date.subtract(const Duration(days: 1))); _loadDay(); },
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: Text(s.get('previous_day')),
              )),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton(
                onPressed: () { setState(() => _date = DateTime.now()); _loadDay(); },
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: Text(s.get('today')),
              )),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton(
                onPressed: () { setState(() => _date = _date.add(const Duration(days: 1))); _loadDay(); },
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: Text(s.get('next_day')),
              )),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator()))
        else if (_error != null)
          Card(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              const Icon(Icons.cloud_off_rounded, size: 34),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              TextButton.icon(onPressed: _loadDay, icon: const Icon(Icons.refresh), label: Text(s.get('retry'))),
            ]),
          ))
        else if (_timings != null)
          Card(child: Column(children: [
            for (final row in rows)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(row.$3, color: theme.colorScheme.primary),
                ),
                title: Text(row.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: Text(_time(_timings![row.$1]), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              ),
          ])),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: Text(s.get('ramadan_calendar'), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900))),
          DropdownButton<int>(
            value: _hijriYear,
            items: [for (var year = 1430; year <= 1500; year++)
              DropdownMenuItem(value: year, child: Text('$year AH'))],
            onChanged: (value) { if (value != null) setState(() { _hijriYear = value; _ramadan = const []; }); },
          ),
        ]),
        const SizedBox(height: 5),
        Text(s.get('ramadan_note'), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: _ramadanLoading ? null : _loadRamadan,
          icon: _ramadanLoading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.calendar_month_rounded),
          label: Text(s.get('show_ramadan')),
        )),
        if (_ramadan.isNotEmpty) ...[
          const SizedBox(height: 10),
          Card(child: Column(children: [
            Padding(padding: const EdgeInsets.all(12), child: Row(children: [
              Expanded(flex: 1, child: Text(s.get('day'), style: const TextStyle(fontWeight: FontWeight.w900))),
              Expanded(flex: 2, child: Text(s.get('gregorian_date'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900))),
              Expanded(flex: 2, child: Text(s.get('suhoor'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900))),
              Expanded(flex: 2, child: Text(s.get('iftar'), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w900))),
            ])),
            const Divider(height: 1),
            for (final day in _ramadan)
              Builder(builder: (context) {
                final timings = Map<String, dynamic>.from(day['timings'] as Map? ?? {});
                final date = Map<String, dynamic>.from(day['date'] as Map? ?? {});
                final hijri = Map<String, dynamic>.from(date['hijri'] as Map? ?? {});
                final gregorian = Map<String, dynamic>.from(date['gregorian'] as Map? ?? {});
                return Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(children: [
                  Expanded(flex: 1, child: Text(hijri['day']?.toString() ?? '')),
                  Expanded(flex: 2, child: Text(gregorian['date']?.toString() ?? '', textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text(_time(timings['Fajr']), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text(_time(timings['Maghrib']), textAlign: TextAlign.end)),
                ]));
              }),
          ])),
        ],
        const SizedBox(height: 10),
        Text(s.get('prayer_calculation_disclaimer'), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}
