import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/news_store.dart';

/// Bottom sheet "Atur Kabar Lapak": terima semua kabar atau bisukan
/// notifikasinya. Mengembalikan `true` jika pengaturan disimpan.
class NewsMuteSheet extends StatefulWidget {
  const NewsMuteSheet({
    super.key,
    required this.umkmId,
    required this.lapakName,
  });

  final String umkmId;
  final String lapakName;

  static Future<bool?> show(
    BuildContext context, {
    required String umkmId,
    required String lapakName,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => NewsMuteSheet(umkmId: umkmId, lapakName: lapakName),
    );
  }

  @override
  State<NewsMuteSheet> createState() => _NewsMuteSheetState();
}

class _NewsMuteSheetState extends State<NewsMuteSheet> {
  late bool _muted = NewsStore.instance.isMuted(widget.umkmId);

  void _save() {
    // TODO: implement backend — simpan pengaturan bisukan di server.
    NewsStore.instance.setMuted(widget.umkmId, _muted);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Atur Kabar Lapak',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.lapakName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih apakah kamu ingin menerima notifikasi kabar dari lapak ini.',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _OptionCard(
              title: 'Terima semua kabar',
              subtitle: 'Info stok baru, promo, dan pembaruan lapak.',
              selected: !_muted,
              onTap: () => setState(() => _muted = false),
            ),
            const SizedBox(height: 12),
            _OptionCard(
              title: 'Bisukan kabar lapak ini',
              subtitle: 'Sampai kamu mengaktifkannya kembali.',
              selected: _muted,
              onTap: () => setState(() => _muted = true),
            ),
            const SizedBox(height: 14),
            const Text(
              'Lapak tetap tersimpan dan kabarnya tetap bisa dibaca di halaman '
              'lapak. Hanya notifikasinya yang dibisukan.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(label: 'Simpan Pengaturan', onPressed: _save),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'Batal',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
              ),
              child: selected
                  ? Container(
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
