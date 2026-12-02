import 'package:flutter/material.dart';

import '../api.dart';
import '../i18n.dart';
import '../theme.dart';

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

  Widget _timeChip(int day, bool open) {
    final raw = (open ? hours[day]['opens_at'] : hours[day]['closes_at'])
        .toString();
    final v = raw.length > 5 ? raw.substring(0, 5) : raw;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => pickTime(day, open),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: kBrandTint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(v,
            style: const TextStyle(
                fontSize: 13.5, fontWeight: FontWeight.w700, color: kBrand)),
      ),
    );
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
              : ListView(padding: const EdgeInsets.all(12), children: [
              Card(
                child: Column(children: [
                  for (var d = 0; d < 7; d++) ...[
                    if (d > 0) const Divider(height: 1, indent: 14, endIndent: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      child: Row(children: [
                        SizedBox(
                          width: 64,
                          child: Text(days[d],
                              style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: hours[d]['is_closed'] == true
                                      ? kMuted
                                      : kInk)),
                        ),
                        if (hours[d]['is_closed'] == true)
                          Text(T.s('closed_day'),
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  color: kMuted,
                                  fontStyle: FontStyle.italic))
                        else ...[
                          _timeChip(d, true),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Text('—',
                                style: TextStyle(color: kMuted)),
                          ),
                          _timeChip(d, false),
                        ],
                        const Spacer(),
                        Switch(
                            value: hours[d]['is_closed'] != true,
                            onChanged: (v) =>
                                setState(() => hours[d]['is_closed'] = !v)),
                      ]),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 14),
              FilledButton(
                  onPressed: saving ? null : save,
                  child: Text(T.s('save'))),
            ]),
    );
  }
}
