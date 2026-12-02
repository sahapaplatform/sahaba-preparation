import 'package:flutter/material.dart';

import '../api.dart';
import '../i18n.dart';

// ===================== items =====================
// تبويب المنيو: كل صنف وتحته مجموعات إضافاته وخياراتها، وكل صنف وكل خيار
// ليهم سويتش بيخفي/يظهر من عند العميل. الصنف بيتقفل بـ is_available على
// menu_items، والخيار بـ is_active على modifier_options — دالة المنيو العامة
// للعميل بتفلتر الاتنين، فالتغيير بيظهر للعميل على طول.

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

  void _fail(void Function() revert) {
    if (mounted) {
      setState(revert);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(T.s('error'))));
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
      _fail(() => it['is_available'] = !v);
    } finally {
      toggling.remove(it['id']);
    }
  }

  Future<void> toggleOption(dynamic o, bool v) async {
    if (toggling.contains(o['id'])) return;
    toggling.add(o['id']);
    setState(() => o['is_active'] = v);
    try {
      await Api.call('PATCH', 'app/modifier-options/${o['id']}',
          body: {'is_active': v});
    } catch (_) {
      _fail(() => o['is_active'] = !v);
    } finally {
      toggling.remove(o['id']);
    }
  }

  String _price(dynamic o) {
    final p = o['price'];
    final n = p is num ? p : num.tryParse('$p') ?? 0;
    return n == 0 ? '' : '+$n ${T.s('egp')}';
  }

  Widget _itemTile(dynamic it) {
    final groups = (it['modifier_groups'] as List?) ?? [];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(children: [
        SwitchListTile(
          title: Text(it['name'],
              style: const TextStyle(fontWeight: FontWeight.w600)),
          value: it['is_available'] == true,
          onChanged: (v) => toggle(it, v),
        ),
        for (final g in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('${g['name']}',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary)),
            ),
          ),
          for (final o in (g['options'] as List?) ?? [])
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16),
              child: SwitchListTile(
                dense: true,
                title: Text('${o['name']}',
                    style: const TextStyle(fontSize: 14)),
                subtitle: _price(o).isEmpty ? null : Text(_price(o)),
                value: o['is_active'] == true,
                onChanged: (v) => toggleOption(o, v),
              ),
            ),
        ],
        if (groups.isNotEmpty) const SizedBox(height: 4),
      ]),
    );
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
                      for (final it in e.value) _itemTile(it),
                    ],
                  ]),
                ),
    );
  }
}
