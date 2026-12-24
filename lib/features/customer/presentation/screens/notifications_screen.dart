import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/backend/storage_urls.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/load_error.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/pull_refresh.dart';
import '../../../news/data/news_repository.dart';
import '../../../news/presentation/screens/news_detail_screen.dart';
import '../../data/notifications_store.dart';
import '../../models/app_notification.dart';
import 'detail_lapak_screen.dart';
import 'my_reviews_screen.dart';
import '../../data/umkm_repository.dart';

/// Daftar notifikasi pelanggan:
/// - Kabar dari lapak favorit → membuka Kabar Lapak
/// - Ulasan berhasil diposting → membuka daftar ulasan milikmu
/// - Lapak baru di sekitarmu (radius 1 km) → membuka detail lapak
/// - Selamat datang di Lalang
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() =>
      Future.wait([NotificationsStore.instance.load(), _syncNearby()]);

  /// Cari lapak baru di sekitar lokasi terakhir; jika belum ada lokasi,
  /// coba ambil diam-diam (tanpa memunculkan dialog izin).
  Future<void> _syncNearby() async {
    var location = LocationStore.instance.last;
    location ??= await const LocationService().currentIfPermitted();
    if (!mounted) return;
    await NotificationsStore.instance.syncNearby(location);
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  /// Membuka detail lapak (diambil dari server).
  Future<void> _openLapak(String? id) async {
    if (id == null) return;
    final loc = LocationStore.instance.last;
    final umkm = await UmkmRepository.byId(
      id,
      lat: loc?.latitude,
      lon: loc?.longitude,
    );
    if (!mounted) return;
    if (umkm == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lapak ini sudah tidak tersedia')),
      );
      return;
    }
    _push(DetailLapakScreen(umkm: umkm));
  }

  Future<void> _openNews(String? id) async {
    if (id == null) return;
    var message = 'Kabar ini sudah tidak tersedia';
    try {
      final news = await NewsRepository.byId(id);
      if (!mounted) return;
      if (news != null) return _push(NewsDetailScreen(news: news));
    } catch (e) {
      message = AuthService.messageFor(e);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _onTap(AppNotification n) {
    NotificationsStore.instance.markRead(n.id);

    switch (n.kind) {
      case NotificationKind.lapakNews:
        _openNews(n.newsId);
      case NotificationKind.reviewPosted:
        _push(MyReviewsScreen(highlightUmkmId: n.umkmId));
      case NotificationKind.newNearby:
        _openLapak(n.umkmId);
      case NotificationKind.welcome:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: PullRefresh(
          onRefresh: _load,
          child: Column(
            children: [
              const LalangHero(
                showBack: true,
                title: Text('Notifikasi'),
              ),
              ElevatedFormCard(
                padding: const EdgeInsets.all(16),
                child: ListenableBuilder(
                  listenable: NotificationsStore.instance,
                  builder: (context, _) => _buildList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    final today = DateUtils.dateOnly(DateTime.now());
    final items = NotificationsStore.instance.items;
    final (recent, older) = (
      [for (final n in items) if (!n.createdAt.isBefore(today)) n],
      [for (final n in items) if (n.createdAt.isBefore(today)) n],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (SessionStore.instance.isLoggedIn) ...[
          if (NotificationsStore.instance.error case final error?)
            LoadError(message: error, onRetry: _load)
          else
            const InfoBanner(
              title: 'Kabar dari lapak favoritmu',
              text: 'Stok baru dan promo dari lapak yang kamu simpan.',
            ),
          const SizedBox(height: 8),
        ],
        for (final (label, group) in [
          ('Hari ini', recent),
          ('Sebelumnya', older),
        ])
          if (group.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            for (final n in group)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _NotificationTile(item: n, onTap: () => _onTap(n)),
              ),
          ],
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: item.unread
          ? AppColors.primaryLight.withValues(alpha: 0.6)
          : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: item.unread
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.thumbPath != null)
                PhotoThumb(
                  url: StorageUrls.newsPhoto(item.thumbPath!),
                  size: 44,
                  radius: 22,
                  fallbackIcon: Icons.campaign_outlined,
                )
              else
                CircleAvatar(
                  radius: 22,
                  backgroundColor:
                      item.unread ? Colors.white : AppColors.fieldFill,
                  foregroundColor: switch (item.kind) {
                    NotificationKind.lapakNews => AppColors.accentOrange,
                    NotificationKind.reviewPosted => AppColors.success,
                    _ => AppColors.primary,
                  },
                  child: Icon(item.icon, size: 22),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppText.body,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        fontSize: AppText.caption,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.unread)
                Semantics(
                  label: 'Belum dibaca',
                  child: Container(
                    margin: const EdgeInsets.only(top: 6, left: 8),
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                )
              else if (item.isTappable)
                const Padding(
                  padding: EdgeInsets.only(top: 2, left: 4),
                  child: Icon(Icons.chevron_right,
                      size: 20, color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
