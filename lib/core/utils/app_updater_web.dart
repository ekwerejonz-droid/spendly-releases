import 'dart:html' as html;

/// Forces a fresh page load on web, bypassing any cached app shell.
///
/// Unregisters all active service worker registrations before reloading.
/// Without this, the browser can re-serve the OLD cached app shell after a
/// reload because the stale service worker intercepts network requests and
/// keeps handing back cached (now-stale) assets. That mismatch between the
/// new index.html and the old cached main.dart.js produces a blank grey screen.
/// Unregistering first ensures the browser fetches everything fresh.
///
/// Selected via the conditional export in [app_updater.dart] when
/// `dart.library.html` is available (web only).
void reloadForUpdate() {
  try {
    // Clear all caches first to ensure a fresh load, not a stale cached version
    if (html.window.caches != null) {
      html.window.caches!.keys().then((cacheKeys) {
        for (final key in cacheKeys) {
          html.window.caches!.delete(key);
        }
      }).catchError((_) {
        // Cache API may not be available — continue anyway
      });
    }

    final serviceWorker = html.window.navigator.serviceWorker;
    if (serviceWorker == null) {
      html.window.location.reload();
      return;
    }
    serviceWorker
        .getRegistrations()
        .then((registrations) {
          for (final registration in registrations) {
            registration.unregister();
          }
          html.window.location.reload();
        })
        .catchError((_) {
          // Could not unregister — still reload so the user is not stuck.
          html.window.location.reload();
        });
  } catch (_) {
    // Service workers not supported or API threw — fall back to plain reload.
    html.window.location.reload();
  }
}
