import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/option_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/news_store.dart';

/// Bottom sheet "Atur Kabar Lapak": terima semua kabar atau bisukan
/// notifikasinya. Mengembalikan pilihan (`true` = bisukan), `null` jika batal.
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
    return AppSheet.show<bool>(
      context,
      NewsMuteSheet(umkmId: umkmId, lapakName: lapakName),
    );
  }

  @override
  State<NewsMuteSheet> createState() => _NewsMuteSheetState();
}

class _NewsMuteSheetState extends State<NewsMuteSheet> {
  late bool _muted = NewsStore.instance.isMuted(widget.umkmId);

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: 'Atur Kabar Lapak',
      subtitle: widget.lapakName,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pilih apakah kamu ingin menerima notifikasi kabar dari lapak ini.',
            style: TextStyle(
              fontSize: AppText.body,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          OptionCard(
            title: 'Terima semua kabar',
            subtitle: 'Info stok baru, promo, dan pembaruan lapak.',
            selected: !_muted,
            onTap: () => setState(() => _muted = false),
          ),
          const SizedBox(height: 12),
          OptionCard(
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
              fontSize: AppText.body,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Simpan Pengaturan',
            trailingIcon: Icons.check,
            onPressed: () => Navigator.pop(context, _muted),
          ),
        ],
      ),
    );
  }
}
