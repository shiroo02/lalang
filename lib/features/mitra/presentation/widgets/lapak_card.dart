import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/lapak.dart';

enum _LapakAction { edit, delete }

/// Card ringkasan satu lapak UMKM (foto, status, toggle Buka/Tutup, statistik).
class LapakCard extends StatelessWidget {
  const LapakCard({
    super.key,
    required this.lapak,
    required this.onToggle,
    this.onModeTap,
    this.onFixRejection,
    this.onEdit,
    this.onDelete,
  });

  final Lapak lapak;

  /// Dipanggil saat switch ditekan. Nilai `true` = ingin membuka lapak.
  final ValueChanged<bool> onToggle;

  /// Ketuk baris "Mode keliling" / "Lokasi tetap".
  final VoidCallback? onModeTap;

  /// Ketuk banner verifikasi ditolak.
  final VoidCallback? onFixRejection;

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  Widget _statusChip() {
    switch (lapak.status) {
      case LapakStatus.approved:
        return StatusChip(
          label: lapak.status.label,
          icon: Icons.check_circle_outline,
          background: AppColors.successLight,
          foreground: AppColors.success,
        );
      case LapakStatus.rejected:
        return StatusChip(
          label: lapak.status.label,
          icon: Icons.error_outline,
          background: AppColors.errorLight,
          foreground: AppColors.error,
        );
      case LapakStatus.pending:
        return StatusChip(
          label: lapak.status.label,
          icon: Icons.schedule,
          background: AppColors.warningLight,
          foreground: AppColors.warning,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRoaming = lapak.type == LapakType.roaming;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PhotoThumb(
                bytes: lapak.photos.firstOrNull,
                url: lapak.coverUrl,
                size: 72,
                radius: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _statusChip(),
                    const SizedBox(height: 8),
                    Text(
                      lapak.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppText.button,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lapak.category,
                      style: const TextStyle(
                        fontSize: AppText.caption,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_LapakAction>(
                padding: EdgeInsets.zero,
                iconSize: 22,
                icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                tooltip: 'Menu lapak',
                onSelected: (action) {
                  switch (action) {
                    case _LapakAction.edit:
                      onEdit?.call();
                    case _LapakAction.delete:
                      onDelete?.call();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _LapakAction.edit,
                    child: Text('Edit lapak'),
                  ),
                  const PopupMenuItem(
                    value: _LapakAction.delete,
                    child: Text('Hapus lapak'),
                  ),
                ],
              ),
            ],
          ),
          if (lapak.status == LapakStatus.pending) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_top_outlined,
                      color: AppColors.warning, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Lapak sedang ditinjau admin dan belum tampil ke '
                      'pelanggan.',
                      style: TextStyle(
                        fontSize: AppText.body,
                        height: 1.4,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (lapak.status == LapakStatus.rejected) ...[
            const SizedBox(height: 14),
            InkWell(
              onTap: onFixRejection,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.error,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                              text: 'Verifikasi Ditolak: ',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            TextSpan(
                              text: '${lapak.rejectionReason ?? ''} '
                                  'Klik di sini untuk memperbarui foto lapak Anda.',
                            ),
                          ],
                        ),
                        style: const TextStyle(
                          fontSize: AppText.body,
                          height: 1.4,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onModeTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          isRoaming
                              ? Icons.local_shipping_outlined
                              : Icons.location_on_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            lapak.type.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: AppText.body,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Text(
                lapak.isOpen ? 'Buka' : 'Tutup',
                style: TextStyle(
                  fontSize: AppText.body,
                  fontWeight: FontWeight.w700,
                  color: lapak.isOpen
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              AppSwitch(value: lapak.isOpen, onChanged: onToggle),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.border),
          ),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 8,
              children: [
                _Stat(icon: Icons.visibility_outlined, text: '${lapak.views} Dilihat'),
                _Stat(icon: Icons.alt_route, text: '${lapak.routeClicks} Klik Rute'),
                // Material tidak punya ikon WhatsApp; ganti dengan SVG/PNG resmi.
                _Stat(icon: Icons.chat_outlined, text: '${lapak.waClicks} Klik WA'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: AppText.caption,
              fontWeight: FontWeight.w500,
              color: AppColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}
