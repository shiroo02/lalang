import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/load_error.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/pull_refresh.dart';
import '../../../../app/app_navigator.dart';
import '../../../../core/session/session_store.dart';
import '../../data/favorites_store.dart';
import '../../models/umkm.dart';
import '../widgets/favorites_empty_view.dart';
import '../widgets/umkm_card.dart';
import 'detail_lapak_screen.dart';
import 'route_screen.dart';

/// Tab "Tersimpan": daftar lapak favorit (atau tampilan kosong).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, this.onExplore});

  /// Dipanggil saat tombol "Mulai Menjelajah" ditekan (pindah ke tab Jelajahi).
  final VoidCallback? onExplore;

  void _open(BuildContext context, Umkm u) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailLapakScreen(umkm: u)),
    );
  }

  void _route(BuildContext context, Umkm u) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RouteScreen(umkm: u)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FavoritesStore.instance,
      builder: (context, _) {
        final items = FavoritesStore.instance.items;
        final isEmpty = items.isEmpty;
        final hero = LalangHero(
          trailing: isEmpty
              ? const SizedBox.shrink()
              : HeroChip('${items.length} lapak'),
          title: const Text('Lapak Favorit Saya'),
          subtitle: 'Pilihan yang kamu simpan',
        );

        return Scaffold(
          backgroundColor: Colors.white,
          body: HeroBody(
            child: PullRefresh(
              onRefresh: FavoritesStore.instance.load,
              fill: isEmpty ? _empty(context) : null,
              child: Column(
                children: [
                  hero,
                  if (!isEmpty)
                    ElevatedFormCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          if (FavoritesStore.instance.error case final error?) ...[
                            LoadError(
                              message: error,
                              onRetry: FavoritesStore.instance.load,
                            ),
                            const SizedBox(height: 12),
                          ],
                          InfoBanner(
                            title: 'Lapak tersimpan',
                            text: LocationStore.instance.last == null
                                ? 'Aktifkan lokasi untuk melihat jarak'
                                : 'Jarak garis lurus dari lokasimu',
                          ),
                          for (final u in items)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: UmkmCard.saved(
                                umkm: u,
                                onTap: () => _open(context, u),
                                onRouteTap: () => _route(context, u),
                                onFavoriteTap: () =>
                                    FavoritesStore.instance.toggle(u.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _empty(BuildContext context) {
    final store = FavoritesStore.instance;
    if (store.loading && !store.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (store.error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Gagal memuat',
            message: store.error,
            actions: [
              PrimaryButton(label: 'Coba lagi', onPressed: store.load),
            ],
          ),
        ),
      );
    }
    return SessionStore.instance.isLoggedIn
        ? FavoritesEmptyView(onExplore: onExplore ?? () {})
        : FavoritesEmptyView.guest(
            onRegister: () => AppNavigator.openRegister(context),
            onLogin: () => AppNavigator.openLogin(context),
          );
  }
}
