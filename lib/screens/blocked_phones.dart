import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

/// آخر قائمة محظورين جاية من السيرفر. مشتركة بين كل شيتات الطلبات،
/// عشان صف «حظر الرقم» يظهر فورًا بدل ما يستنى أول طلب شبكة بارد.
class _BlockedCache {
  static List<Map<String, dynamic>>? items;
  static Future<void>? inflight;
  // حاولنا نجيب القائمة مرة على الأقل (نجحت أو فشلت). بعد المحاولة الأولى
  // الصف بيشتغل بالزرار على طول بدل ما يفضل على سطر «بنتأكد…».
  static bool tried = false;
}

/// Phone numbers this restaurant blocked from ordering, with an unblock button.
class BlockedPhonesScreen extends StatefulWidget {
  const BlockedPhonesScreen({super.key});
  @override
  State<BlockedPhonesScreen> createState() => _BlockedPhonesScreenState();
}

class _BlockedPhonesScreenState extends State<BlockedPhonesScreen> {
  List<Map<String, dynamic>>? items;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones');
      final list = (j['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _BlockedCache.items = list;
      if (mounted) setState(() => items = list);
    } catch (_) {
      if (mounted) setState(() => items = []);
    }
  }

  Future<void> unblock(Map<String, dynamic> it) async {
    try {
      await Api.call('DELETE', 'app/blocked-phones/${it['id']}');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('unblocked_done'))));
      }
    } catch (_) {}
    load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(T.s('blocked_list'))),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : items!.isEmpty
              ? Center(child: Text(T.s('blocked_empty')))
              : ListView(children: [
                  for (final it in items!)
                    ListTile(
                      leading: const Icon(Icons.block),
                      title: Text('${it['phone']}'),
                      trailing: TextButton(
                          onPressed: () => unblock(it),
                          child: Text(T.s('unblock_phone'))),
                    ),
                ]),
    );
  }
}

/// "Block number" / "Unblock" button shown under a customer's phone in order details.
class BlockPhoneButton extends StatefulWidget {
  final String phone;
  const BlockPhoneButton({super.key, required this.phone});
  @override
  State<BlockPhoneButton> createState() => _BlockPhoneButtonState();
}

class _BlockPhoneButtonState extends State<BlockPhoneButton> {
  String? blockedId;
  bool ask = false; // تأكيد جوه نفس الشيت، مش dialog فوقه
  bool busy = false;
  bool loading = _BlockedCache.items == null && !_BlockedCache.tried;

  @override
  void initState() {
    super.initState();
    _apply(_BlockedCache.items);
    _refresh();
  }

  void _apply(List<Map<String, dynamic>>? items) {
    if (items == null) return;
    String? id;
    for (final e in items) {
      if ('${e['phone']}' == widget.phone) id = '${e['id']}';
    }
    blockedId = id;
    loading = false;
  }

  /// التحديث في الخلفية: مبيستناش الشيت خالص، ومهلة أطول من أسوأ حالة
  /// (٢٠ ثانية للطلب + ٢٠ ثانية لإعادة المحاولة + وقت قيام الدالة من الأول).
  Future<void> _refresh() async {
    var f = _BlockedCache.inflight;
    if (f == null) {
      f = _load();
      _BlockedCache.inflight = f;
    }
    try {
      await f;
    } catch (_) {}
    if (identical(_BlockedCache.inflight, f)) _BlockedCache.inflight = null;
    if (mounted) {
      setState(() {
        _apply(_BlockedCache.items);
        // لو الطلب فشل أو خلص من غير قيمة: الصف يبقى شغال بدل ما يفضل
        // «بنتأكد…» للأبد.
        loading = _BlockedCache.items == null && !_BlockedCache.tried;
      });
    }
  }

  Future<void> _load() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones')
          .timeout(const Duration(seconds: 90));
      _BlockedCache.items = (j['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      // شبكة بطيئة أو مقطوعة: القيمة المحفوظة بتفضل زي ما هي، والصف بيفضل شغال عليها.
    } finally {
      _BlockedCache.tried = true;
    }
  }

  void say(String k) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(T.s(k))));

  Future<void> toggle() async {
    if (busy || loading) return;
    // واحد في المرة: التأكيد بيتفتح جوه الشيت نفسه، مفيش dialog فوق الشيت.
    if (blockedId == null && !ask) {
      setState(() => ask = true);
      return;
    }
    setState(() {
      ask = false;
      busy = true;
    });
    final wasBlocked = blockedId != null;
    try {
      if (wasBlocked) {
        final id = blockedId;
        await Api.call('DELETE', 'app/blocked-phones/$id');
        _BlockedCache.items = _BlockedCache.items
            ?.where((e) => '${e['id']}' != id)
            .toList();
        if (mounted) setState(() => blockedId = null);
        if (mounted) say('unblocked_done');
      } else {
        final j = await Api.call('POST', 'app/blocked-phones',
            body: {'phone': widget.phone});
        final item = j['item'];
        final id = item is Map ? '${item['id']}' : null;
        if (id != null) {
          _BlockedCache.items = [
            {'id': id, 'phone': widget.phone},
            ...?_BlockedCache.items,
          ];
        } else {
          _BlockedCache.items = null;
        }
        if (mounted) setState(() => blockedId = id);
        if (mounted) say('blocked_done');
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (_BlockedCache.items == null) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final blocked = blockedId != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (loading)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 1.5)),
            const SizedBox(width: 8),
            Text(T.s('checking'),
                style: TextStyle(
                    fontSize: 12.5, color: Theme.of(context).hintColor)),
          ]),
        )
      else
        TextButton.icon(
          onPressed: busy ? null : toggle,
          icon: Icon(blocked ? Icons.lock_open : Icons.block, size: 16),
          label: Text(T.s(blocked ? 'unblock_phone' : 'block_phone')),
        ),
      if (ask)
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: kDangerTint,
              borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(T.s('block_confirm')),
            const SizedBox(height: 4),
            Row(children: [
              TextButton(
                  onPressed: () => setState(() => ask = false),
                  child: Text(T.s('back'))),
              const SizedBox(width: 8),
              TextButton(
                  onPressed: toggle,
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: Text(T.s('block_phone'))),
            ]),
          ]),
        ),
    ]);
  }
}
