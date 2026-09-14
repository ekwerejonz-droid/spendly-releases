import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/app_logger.dart';

/// Launches the device email client pre-filled with Spendly support details.
///
/// Shows a snackbar when the device cannot open an email client.
Future<void> launchSupportEmail(BuildContext context) async {
  const to = 'support@spendly.app';
  const subject = 'Spendly Support Request';
  const body = 'App version: 1.0.0\nDevice: [platform]\n\nDescribe your issue:';

  final uri = Uri(
    scheme: 'mailto',
    path: to,
    query: _encodeMailtoQuery({'subject': subject, 'body': body}),
  );

  try {
    final launched = await launchUrl(uri);
    if (!launched && context.mounted) {
      _showErrorSnackBar(context);
    }
  } catch (e) {
    AppLogger.error('Could not launch support email', error: e);
    if (context.mounted) {
      _showErrorSnackBar(context);
    }
  }
}

/// Encodes a map of mailto query parameters using standard percent-encoding.
String _encodeMailtoQuery(Map<String, String> params) {
  return params.entries
      .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');
}

void _showErrorSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Could not open email client. Contact support@spendly.app directly.'),
    ),
  );
}
