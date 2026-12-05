import 'package:flutter/material.dart';
import '../api.dart';
import '../i18n.dart';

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
      if (mounted) {
        setState(() => items = (j['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList());
      }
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
  bool ready = false;
  bool ask = false; // تأكيد جوه نفس الشيت، مش dialog فوقه

  @override
  void initState() {
    super.initState();
    check();
  }

  Future<void> check() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones');
      String? id;
      for (final e in (j['items'] as List)) {
        if ('${e['phone']}' == widget.phone) id = '${e['id']}';
      }
      if (mounted) setState(() { blockedId = id; ready = true; });
    } catch (_) {
      if (mounted) setState(() => ready = true);
    }
  }

  void say(String k) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(T.s(k))));

  Future<void> toggle() async {
    // واحد في المرة: التأكيد بيتفتح جوه الشيت نفسه، مفيش dialog فوق الشيت.
    if (blockedId == null && !ask) {
      setState(() => ask = true);
      return;
    }
    setState(() => ask = false);
    try {
      if (blockedId != null) {
        await Api.call('DELETE', 'app/blocked-phones/$blockedId');
        if (mounted) say('unblocked_done');
      } else {
        await Api.call('POST', 'app/blocked-phones', body: {'phone': widget.phone});
        if (mounted) say('blocked_done');
      }
    } catch (_) {}
    check();
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextButton.icon(
        onPressed: toggle,
        icon: Icon(blockedId != null ? Icons.lock_open : Icons.block, size: 16),
        label: Text(T.s(blockedId != null ? 'unblock_phone' : 'block_phone')),
      ),
      if (ask)
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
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
