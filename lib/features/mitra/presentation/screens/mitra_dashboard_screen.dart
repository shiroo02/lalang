import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/lalang_logo_mark.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../data/lapak_store.dart';
import '../../models/lapak.dart';
import '../lapak_actions.dart';
import '../widgets/lapak_card.dart';
import '../widgets/mitra_bottom_nav.dart';

class MitraDashboardScreen extends StatefulWidget {
  const MitraDashboardScreen({super.key, this.embedded = false});

  /// `true` jika dipakai di dalam MitraShell (bottom nav milik shell).
  final bool embedded;

  @override
  State<MitraDashboardScreen> createState() => _MitraDashboardScreenState();
}

class _MitraDashboardScreenState extends State<MitraDashboardScreen> {
  LapakStore get _store => LapakStore.instance;

  void _onNavTap(int index) {
    if (index == 1) return; // sudah di Lapak Saya
    // TODO: navigasi ke Home (0), Statistik (2), Akun (3) — hanya di mode mandiri
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      bottomNavigationBar: widget.embedded
          ? null
          : MitraBottomNav(currentIndex: 1, onTap: _onNavTap),
      body: Column(
        children: [
          const ScreenHeader(
            title: 'Lapak Saya',
            subtitle: 'Lalang · Kelola usaha Anda',
            titleSize: 28,
            trailing: LalangLogoMark(),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final lapaks = _store.items;
                final remaining = LapakRules.maxPerAccount - lapaks.length;

                if (_store.loading && lapaks.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_store.error != null && lapaks.isEmpty) {
                  return _LoadError(
                    message: _store.error!,
                    onRetry: _store.load,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _store.load,
                  child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${lapaks.length} dari '
                                '${LapakRules.maxPerAccount} lapak',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Maksimal ${LapakRules.maxPerAccount} lapak '
                                'per akun',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () => LapakActions.addLapak(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('+ Tambah Lapak'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const InfoBanner(
                      text: 'Hanya satu lapak bisa buka. Membuka lapak lain '
                          'akan menutup lapak yang sedang buka.',
                    ),
                    const SizedBox(height: 24),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ringkasan lapak',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          '7 hari terakhir',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (lapaks.isEmpty)
                      _EmptyLapak(onAdd: () => LapakActions.addLapak(context))
                    else
                      for (final lapak in lapaks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: LapakCard(
                            lapak: lapak,
                            onToggle: (wantOpen) =>
                                LapakActions.toggleOpen(context, lapak, wantOpen),
                            onModeTap:
                                (lapak.type == LapakType.roaming && lapak.isOpen)
                                    ? () => LapakActions.openLiveGps(
                                          context,
                                          lapak,
                                        )
                                    : null,
                            onFixRejection: () => LapakActions.edit(
                              context,
                              lapak,
                              focusPhotos: true,
                            ),
                            onEdit: () => LapakActions.edit(context, lapak),
                            onDelete: () => LapakActions.delete(context, lapak),
                          ),
                        ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        remaining > 0
                            ? 'Masih ada $remaining slot untuk usaha Anda '
                                'berikutnya.'
                            : 'Slot lapak sudah penuh.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLapak extends StatelessWidget {
  const _EmptyLapak({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.storefront_outlined,
              size: 48, color: AppColors.primary),
          const SizedBox(height: 12),
          const Text(
            'Belum ada lapak.',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tambahkan lapak pertamamu agar mudah ditemukan tetangga.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: onAdd,
            child: const Text(
              'Tambah Lapak',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined,
                size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.navy, height: 1.5),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
