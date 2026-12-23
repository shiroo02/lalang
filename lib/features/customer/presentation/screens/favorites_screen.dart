import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/lalang_brand.dart';
import '../../../../core/widgets/lalang_hero.dart';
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
          height: 0,
          leading: const LalangBrand(),
          trailing: isEmpty
              ? const SizedBox.shrink()
              : HeroChip('${items.length} lapak'),
          title: const Text('Lapak Favorit Saya'),
          subtitle: 'Lalang · Pilihan yang kamu simpan',
        );

        return Scaffold(
          backgroundColor: Colors.white,
          body: isEmpty
              ? Column(
                  children: [
                    hero,
                    Expanded(
                      child: FavoritesStore.instance.loading
                          ? const Center(child: CircularProgressIndicator())
                          : SessionStore.instance.isLoggedIn
                              ? FavoritesEmptyView(
                                  onExplore: onExplore ?? () {},
                                )
                              : FavoritesEmptyView.guest(
                                  onRegister: () =>
                                      AppNavigator.openRegister(context),
                                  onLogin: () =>
                                      AppNavigator.openLogin(context),
                                ),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      hero,
                      ElevatedFormCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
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
        );
      },
    );
  }
}
