import 'package:flutter/material.dart';

import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/lapak_store.dart';
import '../lapak_actions.dart';

/// Pengganti isi saat daftar lapak masih kosong: memuat, gagal, atau memang
/// belum punya lapak. Mendengarkan [LapakStore] sendiri karena dipanggil dengan
/// `const`, jadi tidak ikut dibangun ulang bersama pemanggilnya.
class NoLapakCard extends StatelessWidget {
  const NoLapakCard({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LapakStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => _card(context, store),
    );
  }

  Widget _card(BuildContext context, LapakStore store) {
    return ElevatedFormCard(
      child: store.loading && !store.loaded
          ? const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          : store.error != null
              ? EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: store.error!,
                  actions: [
                    PrimaryButton(label: 'Coba lagi', onPressed: store.load),
                  ],
                )
              : EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Belum ada lapak.',
                  message:
                      'Tambahkan lapak pertamamu agar mudah ditemukan tetangga.',
                  actions: [
                    PrimaryButton(
                      label: 'Tambah Lapak',
                      trailingIcon: Icons.add,
                      onPressed: () => LapakActions.addLapak(context),
                    ),
                  ],
                ),
    );
  }
}
