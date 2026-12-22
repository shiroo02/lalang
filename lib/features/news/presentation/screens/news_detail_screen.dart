import 'package:flutter/material.dart';

import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/whatsapp.dart';
import '../../../../core/widgets/centered_header.dart';
import '../../../../core/widgets/demo_label.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../admin/data/admin_models.dart' show ReportKind;
import '../../../news/data/news_store.dart';
import '../../../customer/data/favorites_store.dart';
import '../../../customer/presentation/widgets/login_required_sheet.dart';
import '../../../customer/presentation/widgets/report_sheet.dart';
import '../../../customer/presentation/screens/detail_lapak_screen.dart';
import '../../models/lapak_news.dart';
import '../widgets/news_mute_sheet.dart';
import '../../../../core/backend/storage_urls.dart';
import '../../../customer/data/umkm_repository.dart';
import '../../../customer/models/umkm.dart';

/// Layar "Kabar Lapak": isi satu kabar dari lapak (judul, foto, teks), tombol
/// Hubungi via WA / Lihat Lapak, dan "Atur kabar" untuk membisukan.
/// Dengan [preview] = true dipakai Mitra untuk melihat tampilan pelanggan.
class NewsDetailScreen extends StatefulWidget {
  const NewsDetailScreen({super.key, required this.news, this.preview = false});

  final LapakNews news;
  final bool preview;

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  int _index = 0;
  Umkm? _umkm;

  @override
  void initState() {
    super.initState();
    if (!widget.preview) _loadUmkm();
  }

  /// Data lapak (untuk tombol Lihat Lapak & Hubungi via WA) dari server.
  Future<void> _loadUmkm() async {
    try {
      final umkm = await UmkmRepository.byId(widget.news.umkmId);
      if (mounted) setState(() => _umkm = umkm);
    } catch (_) {}
  }

  LapakNews get _news => widget.news;

  bool get _hasBytes => _news.photos.isNotEmpty;

  Widget _photo(int i, {double? size, double radius = 16}) {
    return PhotoThumb(
      bytes: _hasBytes ? _news.photos[i] : null,
      url: !_hasBytes && _news.photoPaths.isNotEmpty
          ? StorageUrls.newsPhoto(_news.photoPaths[i])
          : null,
      asset: !_hasBytes && _news.photoPaths.isEmpty
          ? _news.photoAssets[i]
          : null,
      size: size ?? 64,
      width: size == null ? double.infinity : null,
      height: size == null ? double.infinity : null,
      radius: radius,
      fallbackIcon: Icons.campaign_outlined,
    );
  }

  Future<void> _openMute() async {
    final saved = await NewsMuteSheet.show(
      context,
      umkmId: _news.umkmId,
      lapakName: _news.lapakName,
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan kabar disimpan')),
      );
    }
  }

  Future<void> _reportNews() async {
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
      kind: ReportKind.news,
      targetName: _news.lapakName,
      contentTitle: _news.title,
      contentBody: _news.body,
      publishedAt: _news.publishedAt,
      newsId: _news.id,
      dedupeKey: 'news:${_news.id}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final news = _news;
    final umkm = _umkm;
    final count = news.photoCount;

    return ListenableBuilder(
      listenable: Listenable.merge([FavoritesStore.instance, NewsStore.instance]),
      builder: (context, _) {
        final loggedIn = SessionStore.instance.isLoggedIn;
        final saved = FavoritesStore.instance.isFavorite(news.umkmId);
        final muted = NewsStore.instance.isMuted(news.umkmId);
        final canMute = !widget.preview && loggedIn && saved;
        final actionsEnabled = !widget.preview && umkm != null;

        final String infoTitle;
        final String infoText;
        if (widget.preview) {
          infoTitle = 'Pratinjau tampilan pelanggan';
          infoText = 'Beginilah kabar ini akan terlihat oleh pelanggan.';
        } else if (saved && muted) {
          infoTitle = 'Notifikasi dibisukan';
          infoText = 'Kamu tidak menerima notifikasi dari lapak ini. Kabarnya '
              'tetap bisa dibaca di halaman lapak.';
        } else if (saved) {
          infoTitle = 'Dari lapak yang kamu simpan';
          infoText = 'Ingin lebih tenang? Pilih Atur kabar untuk membisukan '
              'notifikasi dari lapak ini.';
        } else {
          infoTitle = 'Kabar dari lapak';
          infoText = 'Simpan lapak ini agar kamu mendapat notifikasi kabar '
              'berikutnya.';
        }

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
                      height: 54,
                      child: OutlinedButton(
                        onPressed: actionsEnabled
                            ? () => WhatsAppLauncher.open(
                                context,
                                number: umkm.waNumber,
                                message: WhatsAppTemplates.news(
                                  news.lapakName,
                                  news.title,
                                ),
                              )
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(
                            color: actionsEnabled
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Hubungi via WA'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Lihat Lapak',
                      height: 54,
                      onPressed: actionsEnabled
                          ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetailLapakScreen(umkm: umkm),
                                ),
                              )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: Column(
            children: [
              const CenteredHeader(title: 'Kabar Lapak'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    const DemoLabel('Pelanggan · Contoh kabar terbit'),
                    Text(
                      news.lapakName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          saved ? Icons.favorite : Icons.favorite_border,
                          size: 17,
                          color: saved
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          saved ? 'Tersimpan' : 'Belum disimpan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: saved
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        if (canMute)
                          InkWell(
                            onTap: _openMute,
                            borderRadius: BorderRadius.circular(8),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: Text(
                                'Atur kabar',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (count > 0) ...[
                      const SizedBox(height: 14),
                      AspectRatio(
                        aspectRatio: 1.4,
                        child: _photo(_index.clamp(0, count - 1).toInt(), radius: 24),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (var i = 0; i < count; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: GestureDetector(
                                onTap: () => setState(() => _index = i),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: i == _index
                                          ? AppColors.primary
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: _photo(i, size: 58, radius: 14),
                                ),
                              ),
                            ),
                          Text(
                            '${_index.clamp(0, count - 1) + 1} / $count foto',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      news.title,
                      style: const TextStyle(
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${Formatters.timeAgo(news.publishedAt)} · Kabar usaha',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      news.body,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.5,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            infoTitle,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            infoText,
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.preview) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton.icon(
                          onPressed: _reportNews,
                          icon: const Icon(Icons.flag_outlined, size: 18),
                          label: const Text('Laporkan kabar ini'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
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
