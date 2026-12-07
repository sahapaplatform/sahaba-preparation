import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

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

  // One switch for a whole modifier group: sets every option in it on/off (options keep their own switches).
  Future<void> toggleGroup(dynamic g, bool v) async {
    for (final o in (g['options'] as List?) ?? []) {
      if ((o['is_active'] == true) != v) await toggleOption(o, v);
    }
  }

  String _money(dynamic v) {
    final d = (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;
    return d == d.roundToDouble()
        ? '${d.toStringAsFixed(0)} ${T.s('egp')}'
        : '${d.toStringAsFixed(2)} ${T.s('egp')}';
  }

  String _price(dynamic o) {
    final p = o['price'];
    final n = p is num ? p : num.tryParse('$p') ?? 0;
    return n == 0 ? '' : '+$n ${T.s('egp')}';
  }

  Widget _thumb(dynamic it) {
    final url = '${it['image_url'] ?? ''}';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? Container(
              width: 52,
              height: 52,
              color: kBrandTint,
              child: const Icon(Icons.fastfood, color: kBrand, size: 26),
            )
          : Image.network(url,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  width: 52,
                  height: 52,
                  color: kBrandTint,
                  child: const Icon(Icons.fastfood, color: kBrand, size: 26))),
    );
  }

  Widget _itemTile(dynamic it) {
    final groups = (it['modifier_groups'] as List?) ?? [];
    final off = it['is_available'] != true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
          child: Column(children: [
            Row(children: [
              _thumb(it),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(it['name'],
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: off ? kMuted : kInk,
                              decoration:
                                  off ? TextDecoration.lineThrough : null)),
                      if ('${it['price'] ?? ''}'.isNotEmpty)
                        Text(_money(it['price']),
                            style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: kBrand)),
                    ]),
              ),
              Switch(
                  value: it['is_available'] == true,
                  onChanged: (v) => toggle(it, v)),
            ]),
            for (final g in groups)
              Container(
                margin: const EdgeInsets.only(top: 6, right: 6),
                decoration: BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 2, 0, 0),
                    child: Row(children: [
                      Expanded(
                        child: Text('${g['name']}',
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: kBrand)),
                      ),
                      Switch(
                          value: ((g['options'] as List?) ?? []).any((o) => o['is_active'] == true),
                          onChanged: (v) => toggleGroup(g, v)),
                    ]),
                  ),
                  for (final o in (g['options'] as List?) ?? [])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${o['name']}',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: o['is_active'] == true
                                            ? kInk
                                            : kMuted)),
                                if (_price(o).isNotEmpty)
                                  Text(_price(o),
                                      style: const TextStyle(
                                          fontSize: 12, color: kMuted)),
                              ]),
                        ),
                        Switch(
                            value: o['is_active'] == true,
                            onChanged: (v) => toggleOption(o, v)),
                      ]),
                    ),
                  const SizedBox(height: 4),
                ]),
              ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = <String, List<dynamic>>{};
    for (final it in items) {
      cats.putIfAbsent(it['category'] ?? '', () => []).add(it);
    }
    return Scaffold(
      appBar: brandedAppBar(T.s('items')),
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
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                        child: Row(children: [
                          Text(e.key,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16.5,
                                  color: kInk)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: kBrandTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('${e.value.length}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: kBrand)),
                          ),
                        ]),
                      ),
                      for (final it in e.value) _itemTile(it),
                    ],
                  ]),
                ),
    );
  }
}
