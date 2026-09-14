/// No-op fallback for non-web platforms.
///
/// Selected via the conditional export in [app_updater.dart] when
/// `dart.library.html` is unavailable (Android, iOS, desktop).
void reloadForUpdate() {
  // Nothing to do on non-web platforms — there's no page to reload.
}
