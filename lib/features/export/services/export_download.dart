// Platform-agnostic file delivery for generated exports (CSV / PDF).
//
// Resolves to [export_download_web.dart]'s `dart:html` Blob download on web,
// and to [export_download_io.dart]'s path_provider + share_plus flow on mobile
// and desktop — so [export_service.dart] can call `deliverFile(...)` without a
// `kIsWeb` guard around the import itself.
export 'export_download_io.dart'
    if (dart.library.html) 'export_download_web.dart';
