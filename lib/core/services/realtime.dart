import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../network/api.dart';
import './secure_store.dart';

/// Doorbell over Supabase Realtime: a change arrives, the screen reloads through the normal
/// API. Best effort only — if the session, the socket or the join fails, the app keeps working
/// on its own token and its slow poll. Nothing here blocks the UI or signs a device out.
class RealtimeFeed {
  RealtimeFeed({
    required this.path,
    required this.token,
    required this.onChange,
    required this.prefKey,
  });

  /// 'app/realtime' for a reception device, 'courier/realtime' for a courier device.
  final String path;

  /// Current app/courier token, read fresh on every attempt.
  final String? Function() token;

  /// Called once per change that this device is allowed to see, with the new
  /// order_events row when the server sent one (order_id + status).
  final void Function(Map<String, dynamic>? record) onChange;

  /// Where this device keeps its Supabase refresh token.
  final String prefKey;

  // نفس عنوان الـapi بالحرف — عشان الـpreview يفتح سوكيت الستيدج مش الإنتاج.
  static const String _base = Api.base;

  final http.Client _http = http.Client();
  WebSocketChannel? _ws;
  StreamSubscription? _sub;
  Timer? _hb;
  Timer? _retry;
  Timer? _keepAlive;
  String? _url;
  String? _anon;
  String? _access;
  String? _refresh;
  List<String> _filters = const [];
  int _ref = 0;
  DateTime _lastSeen = DateTime.now(); // آخر رسالة وصلت من السوكت، لحارس الاتصال
  int _attempt = 0;
  bool _closed = false;

  bool get connected => _ws != null;

  Future<void> start() async {
    _closed = false;
    _refresh = await SecureStore.readKey(prefKey);
    await _connect();
  }

  /// Called when the app comes back to the foreground: reconnect if the socket died.
  Future<void> wake() async {
    if (_closed) return;
    if (connected) return;
    _attempt = 0;
    await _connect();
  }

  void stop() {
    _closed = true;
    _retry?.cancel();
    _keepAlive?.cancel();
    _closeSocket();
    try {
      _http.close();
    } catch (_) {}
  }

  Future<void> _connect() async {
    if (_closed) return;
    _retry?.cancel();
    try {
      final t = token();
      if (t == null) return _later();
      final body = <String, dynamic>{};
      if (_refresh != null && _refresh!.isNotEmpty) body['refresh_token'] = _refresh;
      final r = await _http
          .post(Uri.parse('$_base/$path'),
              headers: {
                'authorization': 'Bearer $t',
                'content-type': 'application/json'
              },
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 20));
      if (_closed) return;
      if (r.statusCode != 200) return _later();
      final j = jsonDecode(r.body);
      if (j is! Map || j['access_token'] is! String) return _later();
      _url = j['url'] as String?;
      _anon = j['anon_key'] as String?;
      _access = j['access_token'] as String;
      final rt = j['refresh_token'];
      if (rt is String && rt.isNotEmpty) {
        _refresh = rt;
        await SecureStore.writeKey(prefKey, rt);
      }
      _filters = (j['filters'] as List?)?.map((e) => '$e').toList() ?? const [];
      if (_url == null || _anon == null || _filters.isEmpty) return _later();
      _open();
      _attempt = 0;
      _keepAlive?.cancel();
      _keepAlive = Timer(const Duration(minutes: 45), _refreshToken);
    } catch (_) {
      _later();
    }
  }

  // Keeps a fresh access token ready for the next join. The live socket is left alone.
  Future<void> _refreshToken() async {
    if (_closed) return;
    final t = token();
    if (t == null || _refresh == null) return;
    try {
      final r = await _http
          .post(Uri.parse('$_base/$path'),
              headers: {
                'authorization': 'Bearer $t',
                'content-type': 'application/json'
              },
              body: jsonEncode({'refresh_token': _refresh}))
          .timeout(const Duration(seconds: 20));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body);
        if (j is Map && j['access_token'] is String) {
          _access = j['access_token'] as String;
          final rt = j['refresh_token'];
          if (rt is String && rt.isNotEmpty) {
            _refresh = rt;
            await SecureStore.writeKey(prefKey, rt);
          }
        }
      }
    } catch (_) {
      // the poll is still there
    }
    // التوكن الجديد لازم يتبعت للسوكت المفتوح كمان: القناة بتقفل عند انتهاء الـJWT القديم
    // ولو محدّدناش الـaccess_token بتاعها، الاشتراك بيموت والسوكت بيفضل مفتوح.
    if (!_closed) {
      if (_ws != null) _pushToken();
      _keepAlive?.cancel();
      _keepAlive = Timer(const Duration(minutes: 45), _refreshToken);
    }
  }

  void _open() {
    _closeSocket();
    final base = _url!.replaceFirst('https://', 'wss://').replaceFirst('http://', 'ws://');
    final url = '$base/realtime/v1/websocket?apikey=${Uri.encodeQueryComponent(_anon!)}&vsn=1.0.0';
    final ch = WebSocketChannel.connect(Uri.parse(url));
    _ws = ch;
    _sub = ch.stream.listen(_onData, onDone: _onClosed, onError: (_) => _onClosed(), cancelOnError: true);
    _hb?.cancel();
    _hb = Timer.periodic(const Duration(seconds: 25), (_) {
      // حارس: لو السوكت مفتوح ومفيش أي رد (ولا حتى رد الـheartbeat) بنعيد الاتصال
      if (DateTime.now().difference(_lastSeen) > const Duration(seconds: 90)) {
        _later();
        return;
      }
      _send({'topic': 'phoenix', 'event': 'heartbeat', 'payload': {}, 'ref': '${++_ref}'});
    });
    ch.ready.then((_) {
      for (var i = 0; i < _filters.length; i++) {
        _join(i);
      }
    }).catchError((_) => _onClosed());
  }

  void _join(int i) {
    final ref = ++_ref;
    _send({
      'topic': 'realtime:orders-$i',
      'event': 'phx_join',
      'payload': {
        'config': {
          'broadcast': {'self': false},
          'presence': {'key': ''},
          'postgres_changes': [
            {'event': '*', 'schema': 'public', 'table': 'order_events', 'filter': _filters[i]}
          ],
          'private': false,
        },
        'access_token': _access,
      },
      'ref': '$ref',
      'join_ref': '$ref',
    });
  }

  // بيتنادى بعد تجديد التوكن: كل قناة مفتوحة بتاخد الـaccess_token الجديد
  void _pushToken() {
    for (var i = 0; i < _filters.length; i++) {
      _send({
        'topic': 'realtime:orders-$i',
        'event': 'access_token',
        'payload': {'access_token': _access},
        'ref': '${++_ref}',
      });
    }
  }

  void _send(Map<String, dynamic> m) {
    try {
      _ws?.sink.add(jsonEncode(m));
    } catch (_) {}
  }

  void _onData(dynamic raw) {
    _lastSeen = DateTime.now();
    Map? d;
    try {
      d = jsonDecode('$raw') as Map;
    } catch (_) {
      return;
    }
    final ev = d['event'];
    if (ev == 'postgres_changes') {
      onChange(_recordOf(d));
      return;
    }
    if (ev == 'phx_reply') {
      final p = d['payload'];
      if (p is Map && p['status'] != 'ok') _later();
      return;
    }
    // السيرفر يقفل القناة (phx_close) أو يرمي خطأ (phx_error) والسوكت بيفضل مفتوح من غير اشتراك،
    // فالتحديثات بتقف من غير ما نعرف. بنعيد الاتصال ونشترك تاني بدل ما نستنى.
    if (ev == 'phx_close' || ev == 'phx_error') {
      _later();
      return;
    }
    if (ev == 'system') {
      final p = d['payload'];
      if (p is Map && p['status'] == 'error') _later();
    }
  }

  // الحدث بيوصّل صف order_events الجديد (order_id + status) جوه payload.data.record،
  // والكيوبت بيستخدمه يشيل الأوردر الملغي على طول بدل ما يستنى الجلب الكامل.
  Map<String, dynamic>? _recordOf(Map d) {
    final p = d['payload'];
    if (p is! Map) return null;
    final data = p['data'];
    if (data is! Map) return null;
    final rec = data['record'];
    if (rec is! Map) return null;
    return Map<String, dynamic>.from(rec);
  }

  void _onClosed() {
    if (_closed) return;
    _later();
  }

  void _later() {
    if (_closed) return;
    _closeSocket();
    _attempt = _attempt >= 5 ? 5 : _attempt + 1;
    const secs = [15, 30, 60, 120, 300];
    _retry?.cancel();
    _retry = Timer(Duration(seconds: secs[_attempt - 1]), _connect);
  }

  void _closeSocket() {
    _lastSeen = DateTime.now();
    _hb?.cancel();
    try {
      _sub?.cancel();
    } catch (_) {}
    try {
      _ws?.sink.close();
    } catch (_) {}
    _sub = null;
    _ws = null;
  }
}
