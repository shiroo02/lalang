import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/backend/storage_urls.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/centered_header.dart';
import '../../../../core/widgets/photo_thumb.dart';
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
    NotificationsStore.instance.load();
    _syncNearby();
  }

  /// Cari lapak baru di sekitar lokasi terakhir; jika belum ada lokasi,
  /// coba ambil diam-diam (tanpa memunculkan dialog izin).
  Future<void> _syncNearby() async {
    var location = LocationStore.instance.last;
    location ??= await const LocationService().currentIfPermitted();
    if (!mounted) return;
    NotificationsStore.instance.syncNearby(location);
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
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const CenteredHeader(title: 'Notifikasi'),
          Expanded(
            child: ListenableBuilder(
              listenable: NotificationsStore.instance,
              builder: (context, _) {
                final items = NotificationsStore.instance.items;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    if (SessionStore.instance.isLoggedIn) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kabar dari lapak favoritmu',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              NotificationsStore.instance.error ??
                                  'Stok baru dan promo dari lapak yang kamu simpan.',
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            _NotificationTile(
                              item: items[i],
                              onTap: () => _onTap(items[i]),
                            ),
                            if (i < items.length - 1)
                              const Divider(height: 1, color: AppColors.border),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isNews = item.kind == NotificationKind.lapakNews;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isNews)
              PhotoThumb(
                url: item.thumbPath == null
                    ? null
                    : StorageUrls.newsPhoto(item.thumbPath!),
                size: 56,
                radius: 16,
                fallbackIcon: Icons.campaign_outlined,
              )
            else
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(item.icon, color: AppColors.textSecondary),
              ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.timeLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (item.unread)
              Container(
                margin: const EdgeInsets.only(top: 6, left: 8),
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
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
    );
  }
}
