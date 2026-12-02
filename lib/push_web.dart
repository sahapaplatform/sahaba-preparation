import 'dart:async';

import 'package:flutter/material.dart';

// ===================== push (web stubs) =====================
// On the web there is no FCM/local-notification alarm: orders refresh by
// polling (orders.dart) and the visibility listener. Every symbol push_native
// exposes exists here as a no-op so callers compile unchanged.

final navKey = GlobalKey<NavigatorState>();
final orderEvents = StreamController<void>.broadcast();
final ringingOrders = <String>{};

Future<void> setupPush() async {}

Future<void> registerPushToken({bool manual = false}) async {}

Future<void> unregisterPushToken() async {}

Future<void> setPushStatus(String s) async {}

Future<void> ringOrderAlarm(String title, String body,
    {int id = 424242, int repeats = 15, String payload = ''}) async {}

Future<void> stopOrderAlarm() async {}

Future<void> stopOrderAlarmFor(String? orderId) async {}
