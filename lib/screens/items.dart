import 'package:flutter/material.dart';

import '../api.dart';
import '../i18n.dart';

// ===================== items =====================

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});
  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  List<dynamic> items = [];
  bool loading = true;
  bool failed = false;
  final toggling = <dynamic>{};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/items');
      if (mounted) {
        setState(() {
          items = j['items'] ?? [];
          loading = false;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> toggle(dynamic it, bool v) async {
    // One in-flight change per item: rapid flips must not race two PATCHes.
    if (toggling.contains(it['id'])) return;
    toggling.add(it['id']);
    setState(() => it['is_available'] = v);
    try {
      await Api.call('PATCH', 'app/items/${it['id']}',
          body: {'is_available': v});
    } catch (_) {
      if (mounted) {
        setState(() => it['is_available'] = !v);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('error'))));
      }
    } finally {
      toggling.remove(it['id']);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = <String, List<dynamic>>{};
    for (final it in items) {
      cats.putIfAbsent(it['category'] ?? '', () => []).add(it);
    }
    return Scaffold(
      appBar: AppBar(title: Text(T.s('items'))),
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
              : items.isEmpty
              ? Center(child: Text(T.s('items_empty')))
              : RefreshIndicator(
                  onRefresh: load,
                  child: ListView(children: [
                    for (final e in cats.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(e.key,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      for (final it in e.value)
                        SwitchListTile(
                          title: Text(it['name']),
                          value: it['is_available'] == true,
                          onChanged: (v) => toggle(it, v),
                        ),
                    ],
                  ]),
                ),
    );
  }
}
