import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

/// Kartu putih satu bagian layar: judul, tautan/keterangan di kanan, lalu isi.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.subtitle,
    this.action,
    this.onAction,
    this.trailing,
    required this.child,
  });

  final String? title;
  final String? subtitle;

  /// Tautan biru di kanan judul.
  final String? action;
  final VoidCallback? onAction;

  /// Pengganti [action], mis. jumlah foto.
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            // Wrap: tautan turun ke baris baru bila teks diperbesar.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(
                  title!,
                  style: const TextStyle(
                    fontSize: AppText.section,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                if (trailing != null)
                  trailing!
                else if (action != null)
                  LinkText(action!, onTap: onAction),
              ],
            ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

/// Tautan biru tebal, mis. "Lihat semua".
class LinkText extends StatelessWidget {
  const LinkText(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: AppText.body,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
