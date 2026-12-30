import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_defaults.dart';
import '../../../../core/config/app_links.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/share_link.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/load_error.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/pull_refresh.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../customer/data/reviews_store.dart';
import '../../../customer/presentation/screens/detail_lapak_screen.dart';
import '../../../news/data/news_store.dart';
import '../../../news/models/lapak_news.dart';
import '../../data/lapak_store.dart';
import '../../data/lapak_umkm_link.dart';
import '../../models/lapak.dart';
import '../lapak_actions.dart';
import '../widgets/lapak_picker.dart';
import '../widgets/news_rows.dart';
import '../widgets/no_lapak_card.dart';
import '../widgets/review_tile.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_tiles.dart';
import 'create_news_screen.dart';
import 'mitra_reviews_screen.dart';
import 'pick_location_screen.dart';

/// Tab "Home" Mitra: lapak aktif, aksi cepat, Kabar Lapak, ulasan terbaru,
/// minat pelanggan, dan pengingat melengkapi data lapak.
class MitraHomeScreen extends StatefulWidget {
  const MitraHomeScreen({super.key, this.onSwitchTab});

  /// Pindah tab di MitraShell (1 = Lapak Saya, 2 = Statistik).
  final ValueChanged<int>? onSwitchTab;

  @override
  State<MitraHomeScreen> createState() => _MitraHomeScreenState();
}

class _MitraHomeScreenState extends State<MitraHomeScreen> {
  static const List<String> _ideas = [
    'Beras dan telur baru tersedia. Yuk, mampir ke toko hari ini!',
    'Promo hari ini: beli 2 gratis 1 sampai stok habis.',
    'Jam buka diperpanjang sampai pukul 21.00 malam ini.',
    'Produk baru sudah tiba. Datang dan lihat langsung!',
  ];

  String? _selectedId;
  int _ideaIndex = 0;
  String? _newsLoadedFor;

  /// Lapak yang sedang dikelola: pilihan pengguna → yang sedang buka → pertama.
  Lapak? _selected(List<Lapak> lapaks) {
    if (lapaks.isEmpty) return null;
    for (final l in lapaks) {
      if (l.id == _selectedId) return l;
    }
    return lapaks.firstWhere((l) => l.isOpen, orElse: () => lapaks.first);
  }

  Future<void> _refresh() {
    final id = _selected(LapakStore.instance.items)?.id;
    return Future.wait([
      LapakStore.instance.load(),
      if (id != null) ...[
        NewsStore.instance.loadForLapak(id),
        ReviewsStore.instance.load(id),
      ],
    ]);
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _pickLapak(Lapak current) async {
    final id = await showLapakPicker(
      context,
      title: 'Ganti lapak',
      currentId: current.id,
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }

  Future<void> _share(Lapak lapak) async {
    await shareLink(
      context,
      subject: lapak.name,
      message: 'Yuk mampir ke ${lapak.name} (${lapak.category}) di Lalang!',
      url: AppLinks.lapak(LapakUmkmLink.umkmIdFor(lapak)),
    );
  }

  Future<void> _checkMap(Lapak lapak) async {
    final last = LocationStore.instance.last;
    final profile = ProfileStore.instance;
    final initial = LatLng(
      lapak.latitude ??
          profile.defaultLat ??
          last?.latitude ??
          AppDefaults.fallbackLat,
      lapak.longitude ??
          profile.defaultLon ??
          last?.longitude ??
          AppDefaults.fallbackLon,
    );

    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => PickLocationScreen(initial: initial)),
    );
    if (result == null || !mounted) return;

    final error = await LapakStore.instance.updateLocation(
      lapak.id,
      result.latitude,
      result.longitude,
    );
    if (!mounted) return;
    LapakActions.snack(context, error ?? 'Titik lokasi usaha diperbarui');
  }

  void _checkContact(Lapak lapak) {
    final number = lapak.whatsapp;

    AppSheet.show<void>(
      context,
      AppSheet(
        title: 'Kontak WhatsApp',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              number.isEmpty ? 'Nomor belum diisi' : number,
              style: const TextStyle(
                fontSize: AppText.section,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pastikan nomor ini masih aktif agar pelanggan bisa menghubungi.',
              style: TextStyle(
                fontSize: AppText.body,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Ubah nomor',
              trailingIcon: Icons.edit_outlined,
              onPressed: () {
                Navigator.pop(context);
                LapakActions.edit(context, lapak);
              },
            ),
            if (number.isNotEmpty) ...[
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'Salin nomor',
                leadingIcon: Icons.copy_outlined,
                onPressed: () async {
                  Navigator.pop(context);
                  await Clipboard.setData(ClipboardData(text: number));
                  if (mounted) LapakActions.snack(context, 'Nomor disalin');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: HeroBody(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            LapakStore.instance,
            NewsStore.instance,
            ReviewsStore.instance,
          ]),
          builder: (context, _) {
            final lapaks = LapakStore.instance.items;
            final lapak = _selected(lapaks);

            // Muat kabar & ulasan lapak terpilih dari server (sekali per lapak).
            if (lapak != null && _newsLoadedFor != lapak.id) {
              _newsLoadedFor = lapak.id;
              final id = lapak.id;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                NewsStore.instance.loadForLapak(id);
                ReviewsStore.instance.load(id);
              });
            }

            return PullRefresh(
              onRefresh: _refresh,
              loadedAt: () => LapakStore.instance.loadedAt,
              child: Column(
                children: [
                  const LalangHero(
                    title: Text('Home Mitra'),
                    subtitle: 'Kelola lapak aktifmu',
                  ),
                  if (lapak == null)
                    const NoLapakCard()
                  else ...[
                    ElevatedFormCard(child: _activeLapak(lapak)),
                    if (LapakStore.instance.error case final error?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 16, 16),
                        child: LoadError(message: error, onRetry: _refresh),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Column(
                        children: [
                          for (final (i, section)
                              in _sections(lapaks, lapak).indexed) ...[
                            if (i > 0) const SizedBox(height: 16),
                            section,
                          ],
                        ],
                      ),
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

  Widget _activeLapak(Lapak lapak) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'LAPAK AKTIF',
                style: TextStyle(
                  fontSize: AppText.caption,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            LinkText('Ganti lapak ›', onTap: () => _pickLapak(lapak)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            PhotoThumb(
              bytes: lapak.photos.firstOrNull,
              url: lapak.coverUrl,
              radius: 20,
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
                      fontSize: AppText.section,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${lapak.type.label} · ${lapak.status.label}',
                    style: const TextStyle(
                      fontSize: AppText.caption,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: AppColors.border),
        ),
        Row(
          children: [
            StatusChip(
              label: lapak.isOpen ? 'Buka' : 'Tutup',
              icon: Icons.circle,
              background:
                  lapak.isOpen ? AppColors.successLight : AppColors.fieldFill,
              foreground:
                  lapak.isOpen ? AppColors.success : AppColors.textSecondary,
            ),
            const Spacer(),
            MergeSemantics(
              child: Semantics(
                label: lapak.isOpen ? 'Tutup lapak' : 'Buka lapak',
                child: AppSwitch(
                  value: lapak.isOpen,
                  onChanged: (wantOpen) =>
                      LapakActions.toggleOpen(context, lapak, wantOpen),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _sections(List<Lapak> lapaks, Lapak lapak) {
    final news = NewsStore.instance.forUmkm(LapakUmkmLink.umkmIdFor(lapak));
    final reviews = ReviewsStore.instance.forLapak(lapak.id);

    return [
      SectionCard(
        title: 'Minat pelanggan',
        subtitle: '7 hari terakhir',
        action: 'Lihat statistik',
        onAction: () => widget.onSwitchTab?.call(2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatTiles(
              views: lapak.views,
              routeClicks: lapak.routeClicks,
              waClicks: lapak.waClicks,
            ),
            const SizedBox(height: 10),
            const Text(
              'Klik WA menunjukkan minat, bukan chat yang terkirim.',
              style: TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      SectionCard(
        title: 'Kelola lapak ini',
        child: LayoutBuilder(
          builder: (context, c) {
            // Dua kolom bila sempit atau teks diperbesar.
            final unit = MediaQuery.textScalerOf(context).scale(66);
            final columns = c.maxWidth >= 4 * unit + 24 ? 4 : 2;
            final width = (c.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (icon, label, onTap) in [
                  (
                    Icons.photo_camera_outlined,
                    'Foto lapak',
                    () => LapakActions.edit(context, lapak, focusPhotos: true),
                  ),
                  (
                    Icons.schedule,
                    'Jam buka',
                    () => LapakActions.edit(context, lapak, focusHours: true),
                  ),
                  (Icons.share_outlined, 'Bagikan', () => _share(lapak)),
                  (
                    Icons.visibility_outlined,
                    'Pratinjau',
                    () => _push(
                      DetailLapakScreen(umkm: LapakUmkmLink.umkmFor(lapak)),
                    ),
                  ),
                ])
                  SizedBox(
                    width: width,
                    child: _QuickTile(icon: icon, label: label, onTap: onTap),
                  ),
              ],
            );
          },
        ),
      ),
      SectionCard(
        title: 'Kabar dari lapakmu',
        action: 'Ide baru',
        onAction: () =>
            setState(() => _ideaIndex = (_ideaIndex + 1) % _ideas.length),
        child: _newsSection(lapak, news),
      ),
      SectionCard(
        title: 'Ulasan terbaru',
        subtitle: 'Untuk ${lapak.name}',
        action: 'Lihat semua',
        onAction: () => _push(MitraReviewsScreen(lapak: lapak)),
        child: (reviews == null || reviews.isEmpty)
            ? Text(
                reviews == null
                    ? ReviewsStore.instance.statusFor(lapak.id)
                    : 'Belum ada ulasan untuk lapak ini.',
                style: const TextStyle(
                  fontSize: AppText.body,
                  color: AppColors.textSecondary,
                ),
              )
            : Column(
                children: [
                  for (final r in reviews.take(2)) ReviewTile(review: r),
                ],
              ),
      ),
      SectionCard(
        title: 'Biar pelanggan mudah mampir',
        child: Column(
          children: [
            _CheckRow(
              title: 'Titik lokasi usaha',
              subtitle: 'Pastikan pin mengarah ke tempat yang tepat.',
              action: 'Cek peta ›',
              onTap: () => _checkMap(lapak),
            ),
            const Divider(height: 1, color: AppColors.border),
            _CheckRow(
              title: 'Kontak WhatsApp',
              subtitle: 'Pastikan nomor usaha masih bisa dihubungi.',
              action: 'Cek kontak ›',
              onTap: () => _checkContact(lapak),
            ),
            if (lapak.type == LapakType.roaming && lapak.isOpen) ...[
              const Divider(height: 1, color: AppColors.border),
              _CheckRow(
                title: 'Lokasi langsung',
                subtitle: 'Bagikan Lokasi Real-time',
                action: 'Buka ›',
                onTap: () => LapakActions.openLiveGps(context, lapak),
              ),
            ],
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${lapaks.length} lapak terdaftar',
                style: const TextStyle(
                  fontSize: AppText.body,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ),
            LinkText('Kelola semua ›', onTap: () => widget.onSwitchTab?.call(1)),
          ],
        ),
      ),
    ];
  }

  Widget _newsSection(Lapak lapak, List<LapakNews> news) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ada produk baru atau info hari ini?',
          style: TextStyle(
            fontSize: AppText.button,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Kabarkan stok baru, promo, atau perubahan jam buka kepada '
          'pelanggan yang menyimpan lapakmu.',
          style: TextStyle(
            fontSize: AppText.body,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.fieldFill,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CONTOH KABAR',
                style: TextStyle(
                  fontSize: AppText.caption,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _ideas[_ideaIndex],
                style: const TextStyle(
                  fontSize: AppText.body,
                  height: 1.4,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Buat Kabar Lapak',
          trailingIcon: Icons.campaign_outlined,
          onPressed: () => _push(CreateNewsScreen(lapak: lapak)),
        ),
        if (news.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Kabar terakhir',
            style: TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          NewsRows(news: news.take(2).toList()),
        ],
        const SizedBox(height: 14),
        const InfoBanner(
          title: 'Siapa yang mendapat notifikasi?',
          text: 'Saat kabar diterbitkan, notifikasi diterima pelanggan yang '
              'menyimpan lapak ini dan tidak membisukan kabarnya.',
        ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
          child: Column(
            children: [
              Icon(icon, size: 24, color: AppColors.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: AppText.body,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: AppText.caption,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              action,
              style: const TextStyle(
                fontSize: AppText.body,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
