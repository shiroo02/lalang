import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import 'app_sheet.dart';

/// Lembar "Bagikan": salin tautan, kirim lewat WhatsApp, atau bagikan ke
/// aplikasi lain (Telegram, Instagram, SMS, email, dst.) lewat lembar bagikan
/// bawaan perangkat.
class ShareSheet {
  ShareSheet._();

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    required String url,
    String? subject,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final fullText = '$message\n$url';

    void snack(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));

    return AppSheet.show<void>(
      context,
      Builder(
        builder: (ctx) => AppSheet(
          title: title,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      url,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Option(
                      icon: Icons.chat,
                      label: 'WhatsApp',
                      onTap: () async {
                        Navigator.pop(ctx);
                        final uri = Uri.parse(
                          'https://wa.me/?text=${Uri.encodeComponent(fullText)}',
                        );
                        try {
                          final ok = await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                          if (!ok) snack('WhatsApp tidak bisa dibuka');
                        } catch (_) {
                          snack('WhatsApp tidak bisa dibuka');
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    _Option(
                      icon: Icons.link,
                      label: 'Salin tautan',
                      onTap: () async {
                        Navigator.pop(ctx);
                        await Clipboard.setData(ClipboardData(text: url));
                        snack('Tautan disalin');
                      },
                    ),
                    const SizedBox(width: 10),
                    _Option(
                      icon: Icons.ios_share,
                      label: 'Bagikan ke aplikasi lain',
                      onTap: () async {
                        Navigator.pop(ctx);
                        try {
                          await SharePlus.instance.share(
                            ShareParams(
                              text: fullText,
                              subject: subject ?? title,
                            ),
                          );
                        } catch (_) {
                          snack('Lembar bagikan tidak bisa dibuka');
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primary,
                  child: Icon(icon, size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
