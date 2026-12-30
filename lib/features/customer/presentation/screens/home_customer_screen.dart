import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/load_error.dart';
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
import '../widgets/search_pill.dart';
import '../widgets/umkm_card.dart';
import 'category_list_screen.dart';
import 'detail_lapak_screen.dart';
import 'notifications_screen.dart';
import 'scan_area_screen.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/pull_refresh.dart';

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
  @override
  void initState() {
    super.initState();
    ProfileStore.instance.addListener(_rebuild);
    LocationStore.instance.addListener(_rebuild);
    DiscoveryStore.instance.refresh();
  }

  @override
  void dispose() {
    ProfileStore.instance.removeListener(_rebuild);
    LocationStore.instance.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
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

  Future<void> _changeLocation() => AturLokasiSheet.show(context);

  Widget _section({
    required String title,
    required String subtitle,
    required HomeCategory category,
    required List<Umkm> items,
    required String emptyText,
    required bool featured,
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
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              emptyText,
              style: const TextStyle(
                fontSize: AppText.body,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else if (featured)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final u in items) ...[
                  SizedBox(
                    width: 222,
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
            padding: const EdgeInsets.symmetric(horizontal: 24),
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
  Widget _buildFeed() {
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
            if (feed.error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: LoadError(
                  message: feed.error!,
                  onRetry: () => feed.refresh(keepContent: true),
                ),
              ),
            _section(
              title: 'Toko di dekatmu',
              subtitle: 'Belanja harian, nggak perlu jauh-jauh.',
              category: HomeCategory.toko,
              items: feed.toko,
              emptyText: 'Belum ada toko dalam radius $radius.',
              featured: false,
            ),
            _section(
              title: 'UMKM pilihan',
              subtitle: 'Rasa lokal yang layak jadi favorit.',
              category: HomeCategory.umkm,
              items: feed.umkm,
              emptyText: 'Belum ada UMKM dalam radius $radius.',
              featured: true,
            ),
            _section(
              title: 'Jasa andalan',
              subtitle: 'Ada yang rusak? Tetangga siap bantu.',
              category: HomeCategory.jasa,
              items: feed.jasa,
              emptyText: 'Belum ada jasa dalam radius $radius.',
              featured: false,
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
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: widget.embedded
          ? null
          : AppBottomNav(
              currentIndex: 0,
              onTap: _onNavTap,
              items: const [
                AppNavItem(icon: Icons.home_outlined, label: 'Home'),
                AppNavItem(icon: Icons.explore_outlined, label: 'Jelajahi'),
                AppNavItem(icon: Icons.bookmark_border, label: 'Tersimpan'),
                AppNavItem(icon: Icons.person_outline, label: 'Akun'),
              ],
            ),
      body: HeroBody(
        child: PullRefresh(
          onRefresh: () => DiscoveryStore.instance.refresh(keepContent: true),
          loadedAt: () => DiscoveryStore.instance.loadedAt,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHero(),
              _buildSearchAndCategories(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildBanner(),
              ),
              const SizedBox(height: 28),

              // Toko / UMKM / Jasa terdekat (dari server)
              ListenableBuilder(
                listenable: Listenable.merge([
                  DiscoveryStore.instance,
                  FavoritesStore.instance,
                ]),
                builder: (context, _) => _buildFeed(),
              ),
              const SizedBox(height: 12),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pin_drop_outlined,
                      size: 18, color: AppColors.textSecondary),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Dibuat untuk kamu dan lingkunganmu.',
                      style:
                          TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    final hour = DateTime.now().hour;
    final greetingIcon = (hour >= 18 || hour < 4)
        ? Icons.nights_stay_outlined
        : Icons.wb_sunny_outlined;
    final name = SessionStore.instance.isLoggedIn
        ? ProfileStore.instance.firstName
        : 'Tamu';

    return LalangHero(
      height: 0,
      leading: _LocationPill(onTap: _changeLocation),
      trailing: ListenableBuilder(
        listenable: NotificationsStore.instance,
        builder: (context, _) => _BellButton(
          hasUnread: NotificationsStore.instance.unreadCount > 0,
          onTap: () => _push(const NotificationsScreen()),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'Halo, $name! ${_greeting()} '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(greetingIcon, size: 16, color: Colors.white),
                ),
              ],
            ),
            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 4),
          const Text('Ada apa di sekitarmu?', style: TextStyle(fontSize: AppText.display)),
        ],
      ),
    );
  }

  /// Kolom cari menimpa tepi bawah hero.
  Widget _buildSearchAndCategories() {
    return Transform.translate(
      offset: const Offset(0, -24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SearchPill(),
            const SizedBox(height: 20),
            Row(
              children: [
                for (final c in HomeCategory.values) ...[
                  if (c != HomeCategory.values.first) const SizedBox(width: 12),
                  Expanded(
                    child: _CategoryButton(
                      category: c,
                      onTap: () => _openCategory(c),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PILIH DEKAT, PILIH LOKAL',
                  style: TextStyle(
                    fontSize: AppText.caption,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Usaha tetangga,\nbanyak ceritanya.',
                  style: TextStyle(
                    fontSize: AppText.section,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Yuk, mulai dukung dari sekitar kita.',
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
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
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: AppColors.primary,
              size: 34,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationPill extends StatelessWidget {
  const _LocationPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryDark.withValues(alpha: 0.55),
      shape: StadiumBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 20, color: AppColors.accentOrangeLight),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LOKASI KAMU',
                      style: TextStyle(
                        fontSize: AppText.caption,
                        letterSpacing: 0.6,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      LocationStore.instance.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppText.caption,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down,
                  size: 18, color: Colors.white),
            ],
          ),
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
        CircleIconButton(
          icon: Icons.notifications_none,
          tooltip: 'Notifikasi',
          onPressed: onTap,
        ),
        if (hasUnread)
          Positioned(
            top: 12,
            right: 13,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: AppColors.error,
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
  const _CategoryButton({required this.category, required this.onTap});

  final HomeCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: AppColors.navy.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  category.icon,
                  size: 24,
                  color: category == HomeCategory.umkm
                      ? AppColors.accentOrange
                      : AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category.title,
                style: const TextStyle(
                  fontSize: AppText.body,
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
      padding: const EdgeInsets.symmetric(horizontal: 24),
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
                    fontSize: AppText.section,
                    fontWeight: FontWeight.w700,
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
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Text(
                'Lihat semua',
                style: TextStyle(
                  fontSize: AppText.body,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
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
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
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
                fontSize: AppText.section,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: AppText.body,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(label: actionLabel, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}
