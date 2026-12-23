import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/utils/whatsapp.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../admin/data/admin_models.dart' show ReportKind;
import '../../../news/data/news_store.dart';
import '../../../news/presentation/screens/news_detail_screen.dart';
import '../../data/favorites_store.dart';
import '../widgets/report_sheet.dart';
import '../../data/notifications_store.dart';
import '../../data/reviews_store.dart';
import '../../models/review.dart';
import '../../models/umkm.dart';
import '../widgets/login_required_sheet.dart';
import '../widgets/review_sheet.dart';
import 'route_screen.dart';
import '../../data/umkm_repository.dart';
import '../../../../core/lbs/location_service.dart';
import '../widgets/category_icon.dart';

class DetailLapakScreen extends StatefulWidget {
  const DetailLapakScreen({super.key, required this.umkm});

  final Umkm umkm;

  @override
  State<DetailLapakScreen> createState() => _DetailLapakScreenState();
}

class _DetailLapakScreenState extends State<DetailLapakScreen> {
  final _pageController = PageController(viewportFraction: 0.9);
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
    ReviewsStore.instance.load(widget.umkm.id);
    NewsStore.instance.loadForLapak(widget.umkm.id);
    final role = ProfileStore.instance.role;
    if (role != 'mitra' && role != 'admin') {
      UmkmRepository.track(widget.umkm.id, 'view'); // statistik "dilihat"
    }
    ReviewsStore.instance.addListener(_onReviewsChanged);
    NewsStore.instance.addListener(_onReviewsChanged);
  }

  late Umkm _umkm = widget.umkm;

  /// Mengambil detail lengkap (jam buka, semua foto, rating) dari server.
  /// Lapak yang belum disetujui (pratinjau Mitra) dibiarkan apa adanya.
  Future<void> _refresh() async {
    final loc = LocationStore.instance.last;
    try {
      final fresh = await UmkmRepository.byId(
        widget.umkm.id,
        lat: loc?.latitude,
        lon: loc?.longitude,
      );
      if (fresh == null || !mounted) return;
      setState(() {
        _umkm = fresh.copyWith(
          distanceMeters:
              loc == null ? _umkm.distanceMeters : fresh.distanceMeters,
        );
      });
    } catch (_) {
      // Tetap memakai data kartu jika gagal dimuat.
    }
  }

  void _onReviewsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ReviewsStore.instance.removeListener(_onReviewsChanged);
    NewsStore.instance.removeListener(_onReviewsChanged);
    _pageController.dispose();
    super.dispose();
  }

  List<Object?> get _photos {
    final u = _umkm;
    if (u.photoBytes.isNotEmpty) return u.photoBytes;
    if (u.photoUrls.isNotEmpty) return u.photoUrls;
    if (u.photoAssets.isNotEmpty) return u.photoAssets;
    if (u.photoAsset != null) return [u.photoAsset];
    return [null];
  }

  Future<void> _writeReview() async {
    // Hanya pengguna yang sudah login yang boleh menulis ulasan.
    final ok = await requireLogin(
      context,
      icon: Icons.rate_review_outlined,
      title: 'Masuk untuk memberi ulasan',
      message:
          'Hanya pengguna yang sudah login yang bisa menulis ulasan. Masuk '
          'atau daftar untuk membagikan pengalamanmu.',
    );
    if (!ok || !mounted) return;

    final draft = await ReviewSheet.show(context, umkm: _umkm);
    if (draft == null || !mounted) return;

    final error = await ReviewsStore.instance.add(
      _umkm.id,
      rating: draft.rating,
      text: draft.text,
    );
    if (error == null) {
      NotificationsStore.instance.addReviewPosted(_umkm);
      _refresh(); // rating & jumlah ulasan dihitung server
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Ulasanmu berhasil dikirim')),
    );
  }

  Future<void> _reportReview(Review r) async {
    final ok = await requireLogin(
      context,
      icon: Icons.flag_outlined,
      title: 'Masuk untuk melaporkan',
      message: 'Hanya pengguna yang sudah login yang bisa melaporkan konten. '
          'Masuk atau daftar untuk melanjutkan.',
    );
    if (!ok || !mounted) return;

    await ReportSheet.show(
      context,
      kind: ReportKind.review,
      targetName: _umkm.name,
      targetId: r.id,
    );
  }

  Future<void> _toggleFavorite() async {
    final ok = await requireLogin(
      context,
      icon: Icons.favorite_border,
      title: 'Simpan ke Tersimpan',
      message: 'Masuk atau daftar untuk menyimpan lapak ini ke daftar favoritmu.',
    );
    if (ok) FavoritesStore.instance.toggle(_umkm.id);
  }

  void _openRoute() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RouteScreen(umkm: _umkm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final umkm = _umkm;
    final photos = _photos;
    final reviews = ReviewsStore.instance.forLapak(umkm.id);
    final myId = ProfileStore.instance.id;
    final alreadyReviewed = myId != null &&
        (reviews?.any((r) => r.userId == myId) ?? false);
    final news = NewsStore.instance.forUmkm(umkm.id);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      UmkmRepository.track(umkm.id, 'wa'); // statistik klik WA
                      WhatsAppLauncher.open(
                        context,
                        number: umkm.waNumber,
                        message: WhatsAppTemplates.general(umkm.name),
                      );
                    },
                    icon: const Icon(Icons.chat, size: 20),
                    label: const Text('Hubungi via WA'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Lihat Rute',
                  leadingIcon: Icons.navigation_outlined,
                  height: 52,
                  onPressed: _openRoute,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          ScreenHeader(
            showBack: true,
            title: umkm.name,
            subtitle: 'Detail lapak · Lalang',
            trailing: ListenableBuilder(
              listenable: FavoritesStore.instance,
              builder: (_, __) {
                final fav = FavoritesStore.instance.isFavorite(umkm.id);
                return Material(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _toggleFavorite,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        fav ? Icons.favorite : Icons.favorite_border,
                        color: fav ? AppColors.primary : AppColors.navy,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Galeri foto
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 230,
                    child: PageView.builder(
                      controller: _pageController,
                      padEnds: false,
                      itemCount: photos.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => Padding(
                        padding: EdgeInsets.only(
                          left: i == 0 ? 20 : 0,
                          right: 10,
                        ),
                        child: _GalleryPhoto(
                          source: photos[i],
                          umkm: umkm,
                          indexLabel: '${i + 1}/${photos.length}',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < photos.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _page ? 22 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? AppColors.primary
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                umkm.name,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.circle,
                                      size: 7, color: AppColors.success),
                                  const SizedBox(width: 6),
                                  Text(
                                    umkm.statusLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            StatusChip(
                              label: umkm.tagline,
                              background: AppColors.primaryLight,
                              foreground: AppColors.primary,
                            ),
                            const SizedBox(width: 10),
                            if (umkm.reviewCount == 0)
                              const Text(
                                'Belum ada penilaian',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              )
                            else ...[
                              const Icon(Icons.star_rounded,
                                  size: 17, color: AppColors.star),
                              const SizedBox(width: 3),
                              Text(
                                '${Formatters.rating(umkm.rating)} (${umkm.reviewCount} ulasan)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          umkm.description ?? umkm.tagline,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Info singkat
                        _Card(
                          child: Column(
                            children: [
                              _InfoRow(
                                icon: Icons.my_location,
                                text:
                                    '${Formatters.meters(umkm.distanceMeters)} dari kamu - Jarak Langsung',
                                color: AppColors.primary,
                              ),
                              if (umkm.priceMin != null &&
                                  umkm.priceMax != null) ...[
                                const SizedBox(height: 14),
                                _InfoRow(
                                  icon: Icons.account_balance_wallet_outlined,
                                  text: Formatters.priceRange(
                                    umkm.priceMin!,
                                    umkm.priceMax!,
                                  ),
                                ),
                              ],
                              if (umkm.address != null) ...[
                                const SizedBox(height: 14),
                                _InfoRow(
                                  icon: Icons.location_on_outlined,
                                  text: umkm.address!,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Jam operasional
                        if (umkm.hours.isNotEmpty)
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Jam operasional',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    Text(
                                      'WITA',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          children: [
                                            for (final h
                                                in umkm.hours.take(4))
                                              _HourRow(hours: h),
                                          ],
                                        ),
                                      ),
                                      const VerticalDivider(
                                        width: 24,
                                        color: AppColors.border,
                                      ),
                                      Expanded(
                                        child: Column(
                                          children: [
                                            for (final h
                                                in umkm.hours.skip(4))
                                              _HourRow(hours: h),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Kabar lapak
                        if (news.isNotEmpty) ...[
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Kabar lapak',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    Text(
                                      '${news.length} kabar',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                for (final n in news)
                                  InkWell(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            NewsDetailScreen(news: n),
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        children: [
                                          PhotoThumb(
                                            url: n.photoPaths.isNotEmpty
                                                ? StorageUrls.newsPhoto(
                                                    n.photoPaths.first)
                                                : null,
                                            size: 52,
                                            radius: 12,
                                            fallbackIcon:
                                                Icons.campaign_outlined,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  n.title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.navy,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  Formatters.timeAgo(
                                                      n.publishedAt),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right,
                                            color: AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Ulasan
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Ulasan',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  Text(
                                    '${umkm.reviewCount} ulasan',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (reviews == null)
                                Text(
                                  ReviewsStore.instance.statusFor(umkm.id),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                )
                              else if (reviews.isEmpty)
                                const Center(
                                  child: Column(
                                    children: [
                                      Text(
                                        'Belum ada ulasan.',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Jadilah yang pertama mencoba dan '
                                        'memberikan ulasan untuk lapak ini!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          height: 1.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                for (final r in reviews)
                                  _ReviewTile(
                                    review: r,
                                    onReport: () => _reportReview(r),
                                  ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: OutlinedButton(
                                  onPressed:
                                      alreadyReviewed ? null : _writeReview,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  child: Text(
                                    alreadyReviewed
                                        ? 'Kamu sudah memberi ulasan'
                                        : reviews?.isEmpty ?? false
                                            ? 'Beri Ulasan Pertama'
                                            : 'Beri Ulasan',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryPhoto extends StatelessWidget {
  const _GalleryPhoto({
    required this.source,
    required this.umkm,
    required this.indexLabel,
  });

  /// Uint8List (hasil unggah), String (path asset), atau null.
  final Object? source;
  final Umkm umkm;
  final String indexLabel;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          color: AppColors.primaryLight,
          alignment: Alignment.center,
          child: CategoryIcon(umkm.category, size: 56, color: AppColors.primary),
        );

    final s = source;
    final Widget image;
    if (s is Uint8List) {
      image = Image.memory(
        s,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (s is String && s.startsWith('http')) {
      image = Image.network(
        s,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder(),
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (s is String) {
      image = Image.asset(
        s,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else {
      image = placeholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        fit: StackFit.expand,
        children: [
          image,
          Positioned(
            right: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                indexLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.color = AppColors.navy,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 22, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: color),
          ),
        ),
      ],
    );
  }
}

class _HourRow extends StatelessWidget {
  const _HourRow({required this.hours});

  final DayHours hours;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            hours.day,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          Text(
            hours.hours,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.onReport});

  final Review review;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              review.name.isEmpty ? '?' : review.name[0].toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        review.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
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
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: onReport,
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.flag_outlined,
                          size: 17,
                          color: AppColors.textSecondary,
                          semanticLabel: 'Laporkan ulasan',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        i <= review.rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 16,
                        color: AppColors.star,
                      ),
                  ],
                ),
                if (review.text.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    review.text,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
