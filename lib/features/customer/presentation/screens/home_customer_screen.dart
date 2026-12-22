import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/lalang_logo_mark.dart';
import '../../../../core/config/app_defaults.dart';
import '../../../../core/lbs/location_service.dart';
import '../../data/discovery_store.dart';
import '../../data/favorites_store.dart';
import '../../data/notifications_store.dart';
import '../../models/home_category.dart';
import '../../models/umkm.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/session/session_store.dart';
import '../widgets/atur_lokasi_sheet.dart';
import '../widgets/login_required_sheet.dart';
import '../widgets/umkm_card.dart';
import 'category_list_screen.dart';
import 'customer_search_screen.dart';
import 'detail_lapak_screen.dart';
import 'notifications_screen.dart';
import 'scan_area_screen.dart';
import '../../../../core/widgets/primary_button.dart';

class HomeCustomerScreen extends StatefulWidget {
  const HomeCustomerScreen({
    super.key,
    this.embedded = false,
    this.onSwitchTab,
  });

  /// `true` jika dipakai di dalam CustomerShell (bottom nav milik shell).
  final bool embedded;

  /// Pindah tab di CustomerShell.
  final ValueChanged<int>? onSwitchTab;

  @override
  State<HomeCustomerScreen> createState() => _HomeCustomerScreenState();
}

class _HomeCustomerScreenState extends State<HomeCustomerScreen> {
  String _locationName =
      LocationStore.instance.last != null ? 'Lokasi saat ini' : 'Pilih lokasi';

  @override
  void initState() {
    super.initState();
    ProfileStore.instance.addListener(_onProfileChanged);
    DiscoveryStore.instance.refresh();
  }

  @override
  void dispose() {
    ProfileStore.instance.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onProfileChanged() {
    if (mounted) setState(() {});
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _openDetail(Umkm u) => _push(DetailLapakScreen(umkm: u));

  void _openCategory(HomeCategory c) => _push(CategoryListScreen(category: c));

  Future<void> _onFavorite(Umkm u) async {
    final ok = await requireLogin(
      context,
      icon: Icons.favorite_border,
      title: 'Simpan ke Tersimpan',
      message: 'Masuk atau daftar untuk menyimpan lapak ini ke daftar favoritmu.',
    );
    if (ok) FavoritesStore.instance.toggle(u.id);
  }

  Future<void> _changeLocation() async {
    final name = await AturLokasiSheet.show(context);
    if (name != null && mounted) {
      setState(() => _locationName = name);
      DiscoveryStore.instance.refresh(); // muat ulang lapak di sekitar lokasi
    }
  }

  /// Hanya untuk pengembangan/uji: memakai titik pusat cadangan (env.json).
  void _useSamplePoint() {
    LocationStore.instance.update(
      UserLocation(
        latitude: AppDefaults.fallbackLat,
        longitude: AppDefaults.fallbackLon,
        accuracyMeters: 0,
        timestamp: DateTime.now(),
      ),
    );
    setState(() => _locationName = AppDefaults.fallbackPlace);
    DiscoveryStore.instance.refresh();
  }

  Widget _section({
    required String title,
    required String subtitle,
    required HomeCategory category,
    required List<Umkm> items,
    required String emptyText,
    required bool featured,
    required double featuredWidth,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: title,
          subtitle: subtitle,
          onSeeAll: () => _openCategory(category),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              emptyText,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else if (featured)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final u in items) ...[
                  SizedBox(
                    width: featuredWidth,
                    child: UmkmCard.vertical(
                      umkm: u,
                      isFavorite: FavoritesStore.instance.isFavorite(u.id),
                      onFavoriteTap: () => _onFavorite(u),
                      onTap: () => _openDetail(u),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                for (final u in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: UmkmCard.row(umkm: u, onTap: () => _openDetail(u)),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// Toko, UMKM, dan Jasa terdekat dari server.
  Widget _buildFeed(double featuredWidth) {
    final feed = DiscoveryStore.instance;
    final radius = SessionStore.instance.isLoggedIn
        ? '${DiscoveryStore.feedRadiusM ~/ 1000} km'
        : '1 km';

    switch (feed.status) {
      case FeedStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: Center(child: CircularProgressIndicator()),
        );
      case FeedStatus.needsLocation:
        return _FeedNotice(
          icon: Icons.location_off_outlined,
          title: 'Aktifkan lokasimu',
          message: 'Lalang membutuhkan lokasimu untuk menampilkan toko, UMKM, '
              'dan jasa terdekat.',
          actionLabel: 'Atur lokasi',
          onAction: _changeLocation,
          secondaryLabel: kDebugMode ? 'Pakai titik contoh (uji)' : null,
          onSecondary: kDebugMode ? _useSamplePoint : null,
        );
      case FeedStatus.error:
        return _FeedNotice(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat',
          message: feed.error ?? 'Terjadi kesalahan. Coba lagi.',
          actionLabel: 'Coba lagi',
          onAction: feed.refresh,
        );
      case FeedStatus.ready:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section(
              title: 'Toko di dekatmu',
              subtitle: 'Belanja harian, nggak perlu jauh-jauh.',
              category: HomeCategory.toko,
              items: feed.toko,
              emptyText: 'Belum ada toko dalam radius $radius.',
              featured: false,
              featuredWidth: featuredWidth,
            ),
            _section(
              title: 'UMKM pilihan',
              subtitle: 'Rasa lokal yang layak jadi favorit.',
              category: HomeCategory.umkm,
              items: feed.umkm,
              emptyText: 'Belum ada UMKM dalam radius $radius.',
              featured: true,
              featuredWidth: featuredWidth,
            ),
            _section(
              title: 'Jasa andalan',
              subtitle: 'Ada yang rusak? Tetangga siap bantu.',
              category: HomeCategory.jasa,
              items: feed.jasa,
              emptyText: 'Belum ada jasa dalam radius $radius.',
              featured: false,
              featuredWidth: featuredWidth,
            ),
          ],
        );
    }
  }

  void _onNavTap(int index) {
    if (widget.onSwitchTab != null) {
      widget.onSwitchTab!(index);
      return;
    }
    // Mode mandiri (tanpa shell): hanya Jelajahi → Scan Area.
    if (index == 1) _push(const ScanAreaScreen());
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final featuredWidth = (width - 40 - 12) / 2;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      bottomNavigationBar: widget.embedded
          ? null
          : AppBottomNav(
              currentIndex: 0,
              onTap: _onNavTap,
              items: const [
                AppNavItem(icon: Icons.home_outlined, label: 'Home'),
                AppNavItem(icon: Icons.explore_outlined, label: 'Jelajahi'),
                AppNavItem(icon: Icons.favorite_border, label: 'Tersimpan'),
                AppNavItem(icon: Icons.person_outline, label: 'Akun'),
              ],
            ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildHeader(),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildBanner(),
          ),
          const SizedBox(height: 28),

          // Toko / UMKM / Jasa terdekat (dari server)
          ListenableBuilder(
            listenable: Listenable.merge([
              DiscoveryStore.instance,
              FavoritesStore.instance,
            ]),
            builder: (context, _) => _buildFeed(featuredWidth),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.pin_drop_outlined,
                  size: 18, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Text(
                'Dibuat untuk kamu dan lingkunganmu.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final hour = DateTime.now().hour;
    final greetingIcon = (hour >= 18 || hour < 4)
        ? Icons.nights_stay_outlined
        : Icons.wb_sunny_outlined;

    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom AppBar
              Row(
                children: [
                  const LalangLogoMark(size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _changeLocation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'LOKASI KAMU',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 0.6,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _locationName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                size: 20,
                                color: AppColors.navy,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ListenableBuilder(
                    listenable: NotificationsStore.instance,
                    builder: (context, _) => _BellButton(
                      hasUnread: NotificationsStore.instance.unreadCount > 0,
                      onTap: () => _push(const NotificationsScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Halo, ${SessionStore.instance.isLoggedIn ? ProfileStore.instance.firstName : 'Tamu'}! '
                          '${_greeting()} ',
                    ),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Icon(
                        greetingIcon,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ada apa di sekitarmu?',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 16),

              // Search bar palsu: hanya tombol, membuka halaman pencarian
              Material(
                color: AppColors.fieldFill,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _push(const CustomerSearchScreen()),
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: const Row(
                      children: [
                        Icon(Icons.search, color: AppColors.primary, size: 22),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Cari toko, jajanan, atau jasa...',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _CategoryButton(
                      icon: Icons.storefront_outlined,
                      label: 'Toko',
                      onTap: () => _openCategory(HomeCategory.toko),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CategoryButton(
                      icon: Icons.coffee_outlined,
                      label: 'UMKM',
                      onTap: () => _openCategory(HomeCategory.umkm),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CategoryButton(
                      icon: Icons.handshake_outlined,
                      label: 'Jasa',
                      onTap: () => _openCategory(HomeCategory.jasa),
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

  Widget _buildBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        width: double.infinity,
        color: AppColors.primary,
        child: Stack(
          children: [
            Positioned(
              right: -50,
              top: -40,
              bottom: -40,
              width: 210,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PILIH DEKAT, PILIH LOKAL',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 0.8,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Usaha tetangga,\nbanyak ceritanya.',
                          style: TextStyle(
                            fontSize: 22,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Yuk, mulai dukung dari sekitar kita.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: Colors.white,
                      size: 32,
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

class _BellButton extends StatelessWidget {
  const _BellButton({required this.hasUnread, required this.onTap});

  final bool hasUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: const SizedBox(
              width: 48,
              height: 48,
              child: Icon(Icons.notifications_none, color: AppColors.navy),
            ),
          ),
        ),
        if (hasUnread)
          Positioned(
            top: 11,
            right: 13,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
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
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.onSeeAll,
  });

  final String title;
  final String subtitle;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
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
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat semua',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedNotice extends StatelessWidget {
  const _FeedNotice({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 44, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(label: actionLabel, onPressed: onAction),
            if (secondaryLabel != null)
              TextButton(
                onPressed: onSecondary,
                child: Text(secondaryLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
