import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import './blocked_cache.dart';
import '../core/models/blocked_phone.dart';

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
  bool loading = BlockedCache.items == null && !BlockedCache.tried;

  @override
  void initState() {
    super.initState();
    _apply(BlockedCache.items);
    _refresh();
  }

  void _apply(List<BlockedPhone>? items) {
    if (items == null) return;
    String? id;
    for (final e in items) {
      if (e.phone == widget.phone) id = e.id;
    }
    blockedId = id;
    loading = false;
  }

  /// التحديث في الخلفية: مبيستناش الشيت خالص، ومهلة أطول من أسوأ حالة
  /// (٢٠ ثانية للطلب + ٢٠ ثانية لإعادة المحاولة + وقت قيام الدالة من الأول).
  Future<void> _refresh() async {
    var f = BlockedCache.inflight;
    if (f == null) {
      f = _load();
      BlockedCache.inflight = f;
    }
    try {
      await f;
    } catch (_) {}
    if (identical(BlockedCache.inflight, f)) BlockedCache.inflight = null;
    if (mounted) {
      setState(() {
        _apply(BlockedCache.items);
        // لو الطلب فشل أو خلص من غير قيمة: الصف يبقى شغال بدل ما يفضل
        // «بنتأكد…» للأبد.
        loading = BlockedCache.items == null && !BlockedCache.tried;
      });
    }
  }

  Future<void> _load() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones')
          .timeout(const Duration(seconds: 90));
      BlockedCache.items = (j['items'] as List)
          .map((e) => BlockedPhone.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      // شبكة بطيئة أو مقطوعة: القيمة المحفوظة بتفضل زي ما هي، والصف بيفضل شغال عليها.
    } finally {
      BlockedCache.tried = true;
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
        BlockedCache.items =
            BlockedCache.items?.where((e) => e.id != id).toList();
        if (mounted) setState(() => blockedId = null);
        if (mounted) say('unblocked_done');
      } else {
        final j = await Api.call('POST', 'app/blocked-phones',
            body: {'phone': widget.phone});
        final item = j['item'];
        final id = item is Map ? '${item['id']}' : null;
        if (id != null) {
          BlockedCache.items = [
            BlockedPhone(id: id, phone: widget.phone),
            ...?BlockedCache.items,
          ];
        } else {
          BlockedCache.items = null;
        }
        if (mounted) setState(() => blockedId = id);
        if (mounted) say('blocked_done');
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (BlockedCache.items == null) _refresh();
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
