// Platform-agnostic entry point for forcing an app update check.
//
// Resolves to [app_updater_web.dart]'s `dart:html`-backed reload on web, and
// to [app_updater_stub.dart]'s no-op everywhere else — so this file (and
// anything that imports it) is safe to compile on every platform without a
// `kIsWeb` guard around the import itself.
export 'app_updater_stub.dart' if (dart.library.html) 'app_updater_web.dart';
