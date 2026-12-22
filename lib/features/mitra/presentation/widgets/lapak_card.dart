import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/lapak.dart';

enum _LapakAction { edit, delete, approve }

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
    this.onApproveDemo,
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

  /// DEMO: menyetujui lapak berstatus menunggu (menu hanya muncul jika diisi).
  final VoidCallback? onApproveDemo;

  Widget _statusChip() {
    switch (lapak.status) {
      case LapakStatus.approved:
        return const StatusChip(
          label: 'Disetujui',
          icon: Icons.check_circle_outline,
          background: AppColors.successLight,
          foreground: AppColors.success,
        );
      case LapakStatus.rejected:
        return const StatusChip(
          label: 'Ditolak',
          icon: Icons.error_outline,
          background: AppColors.errorLight,
          foreground: AppColors.error,
        );
      case LapakStatus.pending:
        return const StatusChip(
          label: 'Menunggu verifikasi',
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Photo(
                bytes: lapak.photos.isNotEmpty ? lapak.photos.first : null,
                url: lapak.coverUrl,
                asset: lapak.photoAsset,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lapak.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lapak.category,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _statusChip(),
                  ],
                ),
              ),
              PopupMenuButton<_LapakAction>(
                padding: EdgeInsets.zero,
                iconSize: 22,
                icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                onSelected: (action) {
                  switch (action) {
                    case _LapakAction.edit:
                      onEdit?.call();
                    case _LapakAction.delete:
                      onDelete?.call();
                    case _LapakAction.approve:
                      onApproveDemo?.call();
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
                  if (onApproveDemo != null &&
                      lapak.status == LapakStatus.pending)
                    const PopupMenuItem(
                      value: _LapakAction.approve,
                      child: Text('Simulasikan disetujui (demo)'),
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
                        fontSize: 13,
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
                          fontSize: 13,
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
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isRoaming ? 'Mode keliling' : 'Lokasi tetap',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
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
                  fontSize: 15,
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
          Row(
            children: [
              _Stat(icon: Icons.visibility, text: '${lapak.views} Dilihat'),
              _Stat(icon: Icons.alt_route, text: '${lapak.routeClicks} Klik Rute'),
              // Material tidak punya ikon WhatsApp; ganti dengan SVG/PNG resmi.
              _Stat(icon: Icons.chat, text: '${lapak.waClicks} Klik WA'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({this.bytes, this.url, this.asset});

  final Uint8List? bytes;
  final String? url;
  final String? asset;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          color: AppColors.primaryLight,
          alignment: Alignment.center,
          child: const Icon(
            Icons.storefront_outlined,
            color: AppColors.primary,
            size: 32,
          ),
        );

    final Widget image;
    if (bytes != null) {
      image = Image.memory(
        bytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (url != null) {
      image = Image.network(
        url!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder(),
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (asset != null) {
      image = Image.asset(
        asset!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else {
      image = placeholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(width: 80, height: 80, child: image),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
