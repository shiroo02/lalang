import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/button_pair.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/utils/whatsapp.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../admin/data/admin_models.dart' show ReportKind;
import '../../../news/data/news_store.dart';
import '../../../news/models/lapak_news.dart';
import '../../../news/presentation/screens/news_detail_screen.dart';
import '../../data/favorites_store.dart';
import '../widgets/report_sheet.dart';
import '../../data/notifications_store.dart';
import '../../data/reviews_store.dart';
import '../../models/review.dart';
import '../../models/umkm.dart';
import '../widgets/login_required_sheet.dart';
import '../widgets/open_status_chip.dart';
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
  final _pageController = PageController();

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
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                  height: 256 + top,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: photos.length,
                    itemBuilder: (_, i) => _GalleryPhoto(
                      source: photos[i],
                      umkm: umkm,
                      indexLabel: '${i + 1}/${photos.length}',
                    ),
                  ),
                ),
                ElevatedFormCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummary(umkm),
                      const SizedBox(height: 18),
                      _buildActions(umkm),
                      _Section(
                        title: 'Tentang',
                        child: Text(
                          umkm.description ?? umkm.tagline,
                          style: const TextStyle(
                            fontSize: AppText.body,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      if (umkm.address != null)
                        _Section(
                          title: 'Alamat',
                          child: Text(
                            umkm.address!,
                            style: const TextStyle(
                              fontSize: AppText.body,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      if (umkm.hours.isNotEmpty)
                        _Section(
                          title: 'Jam operasional',
                          trailing: const _Note('WITA'),
                          child: Column(
                            children: [
                              for (final h in umkm.hours) _HourRow(hours: h),
                            ],
                          ),
                        ),
                      if (news.isNotEmpty)
                        _Section(
                          title: 'Kabar lapak',
                          trailing: _Note('${news.length} kabar'),
                          child: Column(
                            children: [for (final n in news) _newsTile(n)],
                          ),
                        ),
                      _Section(
                        title: 'Ulasan',
                        trailing: TextButton(
                          onPressed: alreadyReviewed ? null : _writeReview,
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.primary,
                            disabledBackgroundColor: AppColors.fieldFill,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: Text(
                            alreadyReviewed
                                ? 'Kamu sudah memberi ulasan'
                                : reviews?.isEmpty ?? false
                                    ? 'Beri Ulasan Pertama'
                                    : 'Beri Ulasan',
                            style: const TextStyle(
                              fontSize: AppText.caption,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        child: _buildReviews(reviews),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: top + 16,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleIconButton.back(context),
                ListenableBuilder(
                  listenable: FavoritesStore.instance,
                  builder: (_, __) {
                    final fav = FavoritesStore.instance.isFavorite(umkm.id);
                    return CircleIconButton(
                      icon: fav ? Icons.favorite : Icons.favorite_border,
                      color: fav ? AppColors.primary : AppColors.navy,
                      tooltip: fav ? 'Hapus dari Tersimpan' : 'Simpan',
                      onPressed: _toggleFavorite,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Kategori, status, nama, penilaian, jarak, dan kisaran harga.
  Widget _buildSummary(Umkm umkm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: StatusChip(
                label: umkm.tagline,
                background: AppColors.primaryLight,
                foreground: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            OpenStatusChip(umkm),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          umkm.name,
          style: const TextStyle(
            fontSize: AppText.title,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.star_border_rounded,
          iconColor: AppColors.accentOrange,
          text: umkm.reviewCount == 0
              ? 'Belum ada penilaian'
              : '${Formatters.rating(umkm.rating)} (${umkm.reviewCount} ulasan)',
        ),
        const SizedBox(height: 6),
        _InfoRow(
          icon: Icons.my_location,
          text: '${Formatters.meters(umkm.distanceMeters)} dari kamu - Jarak Langsung',
        ),
        if (umkm.priceMin != null && umkm.priceMax != null) ...[
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.account_balance_wallet_outlined,
            text: Formatters.priceRange(umkm.priceMin!, umkm.priceMax!),
          ),
        ],
      ],
    );
  }

  Widget _buildActions(Umkm umkm) {
    return ButtonPair(
      labels: const ['Hubungi via WA', 'Lihat Rute'],
      first: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 48),
        child: FilledButton(
          onPressed: () {
            UmkmRepository.track(umkm.id, 'wa'); // statistik klik WA
            WhatsAppLauncher.open(
              context,
              number: umkm.waNumber,
              message: WhatsAppTemplates.general(umkm.name),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.success,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: AppText.button,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat, size: 20),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Hubungi via WA',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
      second: PrimaryButton(
        label: 'Lihat Rute',
        leadingIcon: Icons.directions_outlined,
        height: 48,
        onPressed: _openRoute,
      ),
    );
  }

  Widget _newsTile(LapakNews n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NewsDetailScreen(news: n)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                PhotoThumb(
                  url: n.photoPaths.isNotEmpty
                      ? StorageUrls.newsPhoto(n.photoPaths.first)
                      : null,
                  size: 52,
                  radius: 12,
                  fallbackIcon: Icons.campaign_outlined,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Formatters.timeAgo(n.publishedAt),
                        style: const TextStyle(
                          fontSize: AppText.caption,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        n.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// `null` = belum dimuat atau gagal.
  Widget _buildReviews(List<Review>? reviews) {
    if (reviews == null) {
      return Text(
        ReviewsStore.instance.statusFor(_umkm.id),
        style: const TextStyle(fontSize: AppText.body, color: AppColors.textSecondary),
      );
    }
    if (reviews.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Belum ada ulasan.',
            style: TextStyle(
              fontSize: AppText.button,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Jadilah yang pertama mencoba dan memberikan ulasan untuk lapak '
            'ini!',
            style: TextStyle(
              fontSize: AppText.body,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        for (final r in reviews)
          _ReviewTile(review: r, onReport: () => _reportReview(r)),
      ],
    );
  }
}

class _GalleryPhoto extends StatelessWidget {
  const _GalleryPhoto({
    required this.source,
    required this.umkm,
    required this.indexLabel,
  });

  /// Uint8List (hasil unggah), String (URL), atau null.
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
    } else if (s is String) {
      image = Image.network(
        s,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder(),
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else {
      image = placeholder();
    }

    return Stack(
        fit: StackFit.expand,
        children: [
          image,
          Positioned(
            right: 16,
            bottom: 36, // di atas kartu yang menimpa foto
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                indexLabel,
                style: const TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      );
  }
}

/// Bagian berjudul di dalam kartu, diawali garis pemisah.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 36, color: AppColors.border),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: AppText.button,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Flexible(child: trailing!),
            ],
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.iconColor = AppColors.primary,
  });

  final IconData icon;
  final String text;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: AppText.body, color: AppColors.navy),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            hours.day,
            style: const TextStyle(fontSize: AppText.body, color: AppColors.textSecondary),
          ),
          Text(
            hours.hours,
            style: const TextStyle(
              fontSize: AppText.body,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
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
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    Text(
                      Formatters.timeAgo(review.postedAt),
                      style: const TextStyle(
                        fontSize: AppText.caption,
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
                      fontSize: AppText.body,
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
