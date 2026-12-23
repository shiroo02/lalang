import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Membuka lembar bagikan bawaan sistem (di web: Web Share). Bila tidak
/// tersedia, tautannya disalin.
Future<void> shareLink(
  BuildContext context, {
  required String subject,
  required String message,
  required String url,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: '$message\n$url',
        subject: subject,
        mailToFallbackEnabled: false, // tanpa Web Share: salin, bukan email
      ),
    );
  } catch (_) {
    String result;
    try {
      await Clipboard.setData(ClipboardData(text: url));
      result = 'Tautan disalin';
    } catch (_) {
      result = 'Tautan tidak bisa dibagikan. Coba lagi.';
    }
    messenger.showSnackBar(SnackBar(content: Text(result)));
  }
}
