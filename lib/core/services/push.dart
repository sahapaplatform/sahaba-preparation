// Push facade: the web build gets no-op stubs, native gets Firebase + local
// notifications. Conditional export keeps dart:io-dependent plugins out of
// the web compilation entirely.
export './push_web.dart' if (dart.library.io) './push_native.dart';
export '../../app/nav_key.dart';
