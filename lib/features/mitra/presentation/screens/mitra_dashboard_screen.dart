import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/load_error.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/pull_refresh.dart';
import '../../data/lapak_store.dart';
import '../../models/lapak.dart';
import '../lapak_actions.dart';
import '../widgets/lapak_card.dart';
import '../widgets/no_lapak_card.dart';

/// Tab "Lapak Saya": daftar lapak beserta status buka dan verifikasinya.
class MitraDashboardScreen extends StatelessWidget {
  const MitraDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LapakStore.instance;

    return Scaffold(
      backgroundColor: Colors.white,
      body: HeroBody(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final lapaks = store.items;
            return PullRefresh(
              onRefresh: store.load,
              child: Column(
                children: [
                  LalangHero(
                    title: const Text('Lapak Saya'),
                    subtitle: 'Kelola usaha Anda',
                    trailing: HeroChip(
                      '${lapaks.length} dari ${LapakRules.maxPerAccount} lapak',
                    ),
                  ),
                  if (lapaks.isEmpty)
                    const NoLapakCard()
                  else ...[
                    const ElevatedFormCard(
                      padding: EdgeInsets.all(16),
                      child: InfoBanner(
                        title:
                            'Maksimal ${LapakRules.maxPerAccount} lapak per akun',
                        text: 'Hanya satu lapak bisa buka. Membuka lapak lain '
                            'akan menutup lapak yang sedang buka.',
                      ),
                    ),
                    if (store.error case final error?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 16, 16),
                        child: LoadError(message: error, onRetry: store.load),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: _list(context, lapaks),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Lapak> lapaks) {
    final remaining = LapakRules.maxPerAccount - lapaks.length;
    return Column(
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Ringkasan lapak',
                style: TextStyle(
                  fontSize: AppText.section,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
            SizedBox(width: 12),
            Text(
              '7 hari terakhir',
              style: TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final lapak in lapaks)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: LapakCard(
              lapak: lapak,
              onToggle: (wantOpen) =>
                  LapakActions.toggleOpen(context, lapak, wantOpen),
              onModeTap: (lapak.type == LapakType.roaming && lapak.isOpen)
                  ? () => LapakActions.openLiveGps(context, lapak)
                  : null,
              onFixRejection: () =>
                  LapakActions.edit(context, lapak, focusPhotos: true),
              onEdit: () => LapakActions.edit(context, lapak),
              onDelete: () => LapakActions.delete(context, lapak),
            ),
          ),
        PrimaryButton(
          label: 'Tambah Lapak',
          trailingIcon: Icons.add,
          onPressed: () => LapakActions.addLapak(context),
        ),
        const SizedBox(height: 14),
        Text(
          remaining > 0
              ? 'Masih ada $remaining slot untuk usaha Anda berikutnya.'
              : 'Slot lapak sudah penuh.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
