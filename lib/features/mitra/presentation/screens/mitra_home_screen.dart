import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/config/app_links.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/lalang_logo_mark.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/share_sheet.dart';
import '../../../../core/config/app_defaults.dart';
import '../../../customer/data/reviews_store.dart';
import '../../../customer/presentation/screens/detail_lapak_screen.dart';
import '../../../news/data/news_store.dart';
import '../../data/lapak_store.dart';
import '../../data/lapak_umkm_link.dart';
import '../../../customer/models/review.dart';
import '../../models/lapak.dart';
import '../lapak_actions.dart';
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

  String _statusLabel(LapakStatus s) {
    switch (s) {
      case LapakStatus.approved:
        return 'Disetujui';
      case LapakStatus.pending:
        return 'Menunggu verifikasi';
      case LapakStatus.rejected:
        return 'Ditolak';
    }
  }

  String _typeLabel(Lapak l) =>
      l.type == LapakType.fixed ? 'Lokasi tetap' : 'Mode keliling';

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _pickLapak(List<Lapak> lapaks, Lapak current) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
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
              const SizedBox(height: 18),
              const Text(
                'Ganti lapak',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              for (final l in lapaks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: PhotoThumb(
                    bytes: l.photos.isNotEmpty ? l.photos.first : null,
                    url: l.coverUrl,
                    asset: l.photoAsset,
                    size: 44,
                    radius: 12,
                  ),
                  title: Text(
                    l.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  subtitle: Text('${_typeLabel(l)} · ${_statusLabel(l.status)}'),
                  trailing: l.id == current.id
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.pop(ctx, l.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }

  Future<void> _share(Lapak lapak) async {
    await ShareSheet.show(
      context,
      title: 'Bagikan lapak',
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

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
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
              const SizedBox(height: 18),
              const Text(
                'Kontak WhatsApp',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                number.isEmpty ? 'Nomor belum diisi' : number,
                style: const TextStyle(fontSize: 16, color: AppColors.navy),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pastikan nomor ini masih aktif agar pelanggan bisa menghubungi.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (number.isNotEmpty) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: number));
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            LapakActions.snack(context, 'Nomor disalin');
                          }
                        },
                        child: const Text('Salin nomor'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        LapakActions.edit(context, lapak);
                      },
                      child: const Text('Ubah nomor'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(
            title: 'Home Mitra',
            subtitle: 'Kelola yang aktif, tumbuh dari sekitar.',
            titleSize: 26,
            trailing: LalangLogoMark(),
          ),
          Expanded(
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

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    if (lapak == null)
                      LapakStore.instance.loading
                          ? const Padding(
                              padding: EdgeInsets.all(40),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : _EmptyHome(
                              onAdd: () => LapakActions.addLapak(context),
                            )
                    else
                      ..._sections(lapaks, lapak),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _sections(List<Lapak> lapaks, Lapak lapak) {
    final umkmId = LapakUmkmLink.umkmIdFor(lapak);
    final lastNews = NewsStore.instance.forUmkm(umkmId).firstOrNull;
    final reviews = ReviewsStore.instance.forLapak(lapak.id);

    return [
      // ---- Lapak aktif ----
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'LAPAK AKTIF',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => _pickLapak(lapaks, lapak),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Text(
                      'Ganti lapak ›',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                PhotoThumb(
                  bytes: lapak.photos.isNotEmpty ? lapak.photos.first : null,
                  url: lapak.coverUrl,
                  asset: lapak.photoAsset,
                  size: 64,
                  radius: 16,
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
                          fontSize: 21,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_typeLabel(lapak)} · ${_statusLabel(lapak.status)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 9,
                        color: lapak.isOpen
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        lapak.isOpen ? 'Buka' : 'Tutup',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: lapak.isOpen
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () =>
                      LapakActions.toggleOpen(context, lapak, !lapak.isOpen),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 1.4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(lapak.isOpen ? 'Tutup lapak' : 'Buka lapak'),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),

      // ---- Kelola lapak ini ----
      const _SectionHeader(title: 'Kelola lapak ini'),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _QuickTile(
              icon: Icons.photo_camera_outlined,
              label: 'Foto lapak',
              onTap: () => LapakActions.edit(context, lapak, focusPhotos: true),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickTile(
              icon: Icons.schedule,
              label: 'Jam buka',
              onTap: () => LapakActions.edit(context, lapak, focusHours: true),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickTile(
              icon: Icons.share_outlined,
              label: 'Bagikan',
              onTap: () => _share(lapak),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickTile(
              icon: Icons.visibility_outlined,
              label: 'Pratinjau',
              onTap: () => _push(
                DetailLapakScreen(umkm: LapakUmkmLink.umkmFor(lapak)),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),

      // ---- Kabar dari lapakmu ----
      _SectionHeader(
        title: 'Kabar dari lapakmu',
        action: 'Ide baru',
        onAction: () =>
            setState(() => _ideaIndex = (_ideaIndex + 1) % _ideas.length),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ada produk baru atau info hari ini?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Kabarkan stok baru, promo, atau perubahan jam buka kepada '
              'pelanggan yang menyimpan lapakmu.',
              style: TextStyle(
                fontSize: 13.5,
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
                      fontSize: 10.5,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _ideas[_ideaIndex],
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: '+ Buat Kabar Lapak',
              onPressed: () => _push(CreateNewsScreen(lapak: lapak)),
            ),
            if (lastNews != null) ...[
              const SizedBox(height: 12),
              Text(
                'Kabar terakhir: ${lastNews.title} · '
                '${Formatters.timeAgo(lastNews.publishedAt)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Siapa yang mendapat notifikasi?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Saat kabar diterbitkan, notifikasi diterima pelanggan yang '
              'menyimpan lapak ini dan tidak membisukan kabarnya.',
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),

      // ---- Ulasan terbaru ----
      _SectionHeader(
        title: 'Ulasan terbaru',
        subtitle: 'Untuk ${lapak.name}',
        action: 'Lihat semua',
        onAction: () => _push(MitraReviewsScreen(lapak: lapak)),
      ),
      const SizedBox(height: 12),
      if (reviews == null || reviews.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            reviews == null
                ? ReviewsStore.instance.statusFor(lapak.id)
                : 'Belum ada ulasan untuk lapak ini.',
            style:
                const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        )
      else
        for (final r in reviews.take(2)) _ReviewTile(review: r),
      const SizedBox(height: 12),

      // ---- Minat pelanggan ----
      _SectionHeader(
        title: 'Minat pelanggan',
        subtitle: '${lapak.name} · 7 hari terakhir',
        action: 'Lihat statistik',
        onAction: () => widget.onSwitchTab?.call(2),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _StatTile(
              icon: Icons.visibility_outlined,
              value: lapak.views,
              label: 'Dilihat',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatTile(
              icon: Icons.alt_route,
              value: lapak.routeClicks,
              label: 'Klik rute',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatTile(
              icon: Icons.chat,
              value: lapak.waClicks,
              label: 'Klik WA',
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      const Text(
        'Klik WA menunjukkan minat, bukan chat yang terkirim.',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 24),

      // ---- Biar pelanggan mudah mampir ----
      const _SectionHeader(title: 'Biar pelanggan mudah mampir'),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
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
          ],
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${lapaks.length} lapak terdaftar',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ),
            InkWell(
              onTap: () => widget.onSwitchTab?.call(1),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  'Kelola semua ›',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(
                action!,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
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
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, size: 24, color: AppColors.primary),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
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

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Text(
                Formatters.timeAgo(review.postedAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= review.rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  size: 20,
                  color: AppColors.star,
                ),
            ],
          ),
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.navy,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 30,
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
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
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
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
                fontSize: 13,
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

class _EmptyHome extends StatelessWidget {
  const _EmptyHome({required this.onAdd});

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
          PrimaryButton(label: '+ Tambah Lapak', onPressed: onAdd),
        ],
      ),
    );
  }
}
