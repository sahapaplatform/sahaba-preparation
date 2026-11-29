import 'package:flutter/material.dart';

import '../api.dart';
import '../i18n.dart';

// ===================== hours =====================

class HoursScreen extends StatefulWidget {
  const HoursScreen({super.key});
  @override
  State<HoursScreen> createState() => _HoursScreenState();
}

class _HoursScreenState extends State<HoursScreen> {
  static const daysAr = [
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت'
  ];
  static const daysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  // Defaults mean the screen can never index an empty list after a failed
  // load (used to crash with RangeError offline).
  List<Map<String, dynamic>> hours = List.generate(
      7,
      (d) => {
            'day_of_week': d,
            'is_closed': false,
            'opens_at': '10:00',
            'closes_at': '23:59',
          });
  bool loading = true;
  bool failed = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/hours');
      final got = {
        for (final h in (j['hours'] as List)) h['day_of_week'] as int: h
      };
      if (!mounted) return;
      setState(() {
        hours = List.generate(
            7,
            (d) => {
                  'day_of_week': d,
                  'is_closed': got[d]?['is_closed'] ?? false,
                  'opens_at': (got[d]?['opens_at'] ?? '10:00').toString(),
                  'closes_at': (got[d]?['closes_at'] ?? '23:59').toString(),
                });
        loading = false;
        failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await Api.call('PUT', 'app/hours', body: {'hours': hours});
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('saved'))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('error'))));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> pickTime(int day, bool open) async {
    final cur = (open ? hours[day]['opens_at'] : hours[day]['closes_at'])
        .toString()
        .split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.tryParse(cur[0]) ?? 10,
          minute: cur.length > 1 ? int.tryParse(cur[1]) ?? 0 : 0),
    );
    if (t == null) return;
    final v =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (open) {
        hours[day]['opens_at'] = v;
      } else {
        hours[day]['closes_at'] = v;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = T.lang == 'ar' ? daysAr : daysEn;
    return Scaffold(
      appBar: AppBar(title: Text(T.s('hours'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : failed
              ? Center(
                  child: TextButton(
                      onPressed: () {
                        setState(() {
                          loading = true;
                          failed = false;
                        });
                        load();
                      },
                      child: Text(T.s('retry'))))
              : ListView(children: [
              for (var d = 0; d < 7; d++)
                ListTile(
                  title: Text(days[d]),
                  subtitle: hours[d]['is_closed'] == true
                      ? Text(T.s('closed_day'))
                      : Text(
                          '${hours[d]['opens_at']} - ${hours[d]['closes_at']}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (hours[d]['is_closed'] != true) ...[
                      IconButton(
                          icon: const Icon(Icons.login),
                          tooltip: T.s('from'),
                          onPressed: () => pickTime(d, true)),
                      IconButton(
                          icon: const Icon(Icons.logout),
                          tooltip: T.s('to'),
                          onPressed: () => pickTime(d, false)),
                    ],
                    Switch(
                        value: hours[d]['is_closed'] != true,
                        onChanged: (v) =>
                            setState(() => hours[d]['is_closed'] = !v)),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                    onPressed: saving ? null : save,
                    child: Text(T.s('save'))),
              ),
            ]),
    );
  }
}
