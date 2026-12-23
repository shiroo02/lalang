import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/lalang_logo_mark.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../app/app_navigator.dart';
import '../../../../core/session/session_store.dart';
import '../../data/favorites_store.dart';
import '../../models/umkm.dart';
import '../widgets/favorite_lapak_card.dart';
import '../widgets/favorites_empty_view.dart';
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

        return Scaffold(
          backgroundColor: isEmpty ? Colors.white : AppColors.pageBg,
          body: Column(
            children: [
              ScreenHeader(
                title: 'Lapak Favorit Saya',
                subtitle: 'Lalang · Pilihan yang kamu simpan',
                trailing: const LalangLogoMark(),
              ),
              Expanded(
                child: isEmpty
                    ? (FavoritesStore.instance.loading
                        ? const Center(child: CircularProgressIndicator())
                        : SessionStore.instance.isLoggedIn
                        ? FavoritesEmptyView(onExplore: onExplore ?? () {})
                        : FavoritesEmptyView.guest(
                            onRegister: () => AppNavigator.openRegister(context),
                            onLogin: () => AppNavigator.openLogin(context),
                          ))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.my_location,
                                    color: AppColors.primary, size: 24),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Lapak tersimpan',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        LocationStore.instance.last == null
                                            ? 'Aktifkan lokasi untuk melihat jarak'
                                            : 'Jarak garis lurus dari lokasimu',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${items.length} lapak',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final u in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: FavoriteLapakCard(
                                umkm: u,
                                onTap: () => _open(context, u),
                                onRouteTap: () => _route(context, u),
                                onUnfavorite: () =>
                                    FavoritesStore.instance.toggle(u.id),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
