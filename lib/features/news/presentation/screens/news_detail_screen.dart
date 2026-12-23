import 'package:flutter/material.dart';

import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/whatsapp.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/status_chip.dart';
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
      url: _hasBytes ? null : StorageUrls.newsPhoto(_news.photoPaths[i]),
      size: size ?? 64,
      width: size == null ? double.infinity : null,
      height: size == null ? double.infinity : null,
      radius: radius,
      fallbackIcon: Icons.campaign_outlined,
    );
  }

  Future<void> _openMute() async {
    final muted = await NewsMuteSheet.show(
      context,
      umkmId: _news.umkmId,
      lapakName: _news.lapakName,
    );
    if (muted == null) return;
    final error = await NewsStore.instance.setMuted(_news.umkmId, muted);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Pengaturan kabar disimpan')),
    );
  }

  Future<void> _reportNews() async {
    final ok = await requireLogin(
      context,
      icon: Icons.flag_outlined,
      title: 'Masuk untuk melaporkan',
      message:
          'Hanya pengguna yang sudah login yang bisa melaporkan konten. '
          'Masuk atau daftar untuk melanjutkan.',
    );
    if (!ok || !mounted) return;

    await ReportSheet.show(
      context,
      kind: ReportKind.news,
      targetName: _news.lapakName,
      targetId: _news.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final news = _news;
    final umkm = _umkm;
    final count = news.photoCount;

    return ListenableBuilder(
      listenable: Listenable.merge([
        FavoritesStore.instance,
        NewsStore.instance,
      ]),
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
          infoText =
              'Kamu tidak menerima notifikasi dari lapak ini. Kabarnya '
              'tetap bisa dibaca di halaman lapak.';
        } else if (saved) {
          infoTitle = 'Dari lapak yang kamu simpan';
          infoText =
              'Ingin lebih tenang? Pilih Atur kabar untuk membisukan '
              'notifikasi dari lapak ini.';
        } else {
          infoTitle = 'Kabar dari lapak';
          infoText =
              'Simpan lapak ini agar kamu mendapat notifikasi kabar '
              'berikutnya.';
        }

        final top = MediaQuery.paddingOf(context).top;

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            top: false, // foto / hero mengisi area status bar
            child: SingleChildScrollView(
              child: Column(
                children: [
                  if (count == 0)
                    const LalangHero(
                      height: 0,
                      showBack: true,
                      title: Text('Kabar Lapak'),
                    )
                  else
                    SizedBox(
                      height: 280 + top,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _photo(_index.clamp(0, count - 1), radius: 0),
                          Positioned(
                            top: top + 16,
                            left: 16,
                            child: CircleIconButton.back(context),
                          ),
                        ],
                      ),
                    ),
                  ElevatedFormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (count > 1) ...[
                          _buildThumbs(count),
                          const SizedBox(height: 16),
                        ],
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: StatusChip(
                            icon: Icons.storefront_outlined,
                            label: news.lapakName,
                            background: AppColors.primaryLight,
                            foreground: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildSavedRow(saved: saved, canMute: canMute),
                        const SizedBox(height: 10),
                        Text(
                          news.title,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.25,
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
                        const SizedBox(height: 12),
                        Text(
                          news.body,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 20),
                        InfoBanner(title: infoTitle, text: infoText),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryButton(
                                label: 'Hubungi via WA',
                                leadingIcon: Icons.chat_outlined,
                                height: 48,
                                onPressed: actionsEnabled
                                    ? () {
                                        UmkmRepository.track(
                                          _news.umkmId,
                                          'wa',
                                        );
                                        WhatsAppLauncher.open(
                                          context,
                                          number: umkm.waNumber,
                                          message: WhatsAppTemplates.news(
                                            news.lapakName,
                                            news.title,
                                          ),
                                        );
                                      }
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: PrimaryButton(
                                label: 'Lihat Lapak',
                                height: 48,
                                onPressed: actionsEnabled
                                    ? () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              DetailLapakScreen(umkm: umkm),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ],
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
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildThumbs(int count) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          GestureDetector(
            onTap: () => setState(() => _index = i),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: i == _index ? AppColors.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: _photo(i, size: 52, radius: 12),
            ),
          ),
        Text(
          '${_index.clamp(0, count - 1) + 1} / $count foto',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildSavedRow({required bool saved, required bool canMute}) {
    final color = saved ? AppColors.primary : AppColors.textSecondary;
    return Row(
      children: [
        Icon(
          saved ? Icons.favorite : Icons.favorite_border,
          size: 17,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            saved ? 'Tersimpan' : 'Belum disimpan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
        if (canMute)
          TextButton(onPressed: _openMute, child: const Text('Atur kabar')),
      ],
    );
  }
}
