import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Writes [bytes] to a temporary file and opens the native share sheet so the
/// user can save it to Files / Drive / send it on. Used on mobile and desktop;
/// the web build swaps in [export_download_web.dart] via the conditional export
/// in [export_download.dart].
Future<void> deliverFile({
  required List<int> bytes,
  required String fileName,
  required String mimeType,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);

  await Share.shareXFiles(
    [XFile(file.path, mimeType: mimeType, name: fileName)],
    subject: fileName,
  );
}
