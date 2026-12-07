import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/i18n.dart';
import './blocked_cache.dart';
import '../core/models/blocked_phone.dart';

export './blocked_cache.dart';
export './block_phone_button.dart';

class BlockedPhonesScreen extends StatefulWidget {
  const BlockedPhonesScreen({super.key});
  @override
  State<BlockedPhonesScreen> createState() => _BlockedPhonesScreenState();
}

class _BlockedPhonesScreenState extends State<BlockedPhonesScreen> {
  List<BlockedPhone>? items;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones');
      final list = (j['items'] as List)
          .map((e) => BlockedPhone.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      BlockedCache.items = list;
      if (mounted) setState(() => items = list);
    } catch (_) {
      if (mounted) setState(() => items = []);
    }
  }

  Future<void> unblock(BlockedPhone it) async {
    try {
      await Api.call('DELETE', 'app/blocked-phones/${it.id}');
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
                      title: Text(it.phone),
                      trailing: TextButton(
                          onPressed: () => unblock(it),
                          child: Text(T.s('unblock_phone'))),
                    ),
                ]),
    );
  }
}

