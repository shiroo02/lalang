import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/button_pair.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../news/data/news_store.dart';
import '../../../news/models/lapak_news.dart';
import '../../../news/presentation/screens/news_detail_screen.dart';
import '../../data/lapak_umkm_link.dart';
import '../../models/lapak.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/news_rows.dart';
import '../widgets/photo_upload_grid.dart';
import '../widgets/section_card.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../news/data/news_repository.dart';

/// "Buat Kabar Lapak": Mitra menulis judul, isi, dan foto barang, lalu
/// menerbitkannya. Pelanggan yang menyimpan lapak (dan tidak membisukannya)
/// akan menerima notifikasi.
class CreateNewsScreen extends StatefulWidget {
  const CreateNewsScreen({super.key, required this.lapak});

  final Lapak lapak;

  @override
  State<CreateNewsScreen> createState() => _CreateNewsScreenState();
}

class _CreateNewsScreenState extends State<CreateNewsScreen> {
  static const int _maxPhotos = 5;
  static const int _maxBody = 500;

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final List<Uint8List> _photos = [];
  bool _busy = false;

  Lapak get _lapak => widget.lapak;
  bool get _canPublish => _lapak.status == LapakStatus.approved;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String get _lapakSubtitle {
    final state = switch (_lapak.status) {
      LapakStatus.approved => _lapak.isOpen ? 'Lapak aktif' : 'Lapak tutup',
      LapakStatus.pending => 'Menunggu verifikasi',
      LapakStatus.rejected => 'Verifikasi ditolak',
    };
    return '$state · ${_lapak.type.label}';
  }

  Future<void> _pickPhotos() async {
    final free = _maxPhotos - _photos.length;
    if (free <= 0) return;

    try {
      final result = await pickPhotos(free: free);
      if (!mounted) return;
      setState(() => _photos.addAll(result.photos));
      if (result.skipped > 0) {
        _snack('${result.skipped} foto dilewati karena tidak bisa diproses');
      }
    } catch (_) {
      if (mounted) _snack('Galeri tidak bisa dibuka. Coba lagi.');
    }
  }

  LapakNews _draft({required String id}) {
    return LapakNews(
      id: id,
      umkmId: LapakUmkmLink.umkmIdFor(_lapak),
      lapakName: _lapak.name,
      title: _title.text.trim(),
      body: _body.text.trim(),
      publishedAt: DateTime.now(),
      photos: List.of(_photos),
    );
  }

  void _preview() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      _snack('Isi judul dan isi kabar dulu untuk melihat pratinjau');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewsDetailScreen(news: _draft(id: 'preview'), preview: true),
      ),
    );
  }

  Future<void> _publish() async {
    if (_busy) return;
    if (!_canPublish) {
      _snack('Kabar hanya bisa diterbitkan untuk lapak yang sudah disetujui');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _busy = true);
    try {
      // Disimpan di server (foto ke Storage). Notifikasi ke pelanggan yang
      // menyimpan lapak ini dibuat otomatis oleh database.
      final news = await NewsRepository.publish(
        lapakId: _lapak.id,
        lapakName: _lapak.name,
        title: _title.text.trim(),
        body: _body.text.trim(),
        photos: List.of(_photos),
      );
      NewsStore.instance.publish(news);

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Kabar diterbitkan. Pelanggan yang menyimpan lapakmu akan diberi tahu.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(AuthService.messageFor(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final news = NewsStore.instance.forUmkm(LapakUmkmLink.umkmIdFor(_lapak));

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomActionBar(
        child: ButtonPair(
          labels: const ['Pratinjau', 'Terbitkan Kabar'],
          first: SecondaryButton(label: 'Pratinjau', onPressed: _preview),
          second: PrimaryButton(
            label: 'Terbitkan Kabar',
            isLoading: _busy,
            onPressed: _canPublish ? _publish : null,
          ),
        ),
      ),
      body: HeroBody(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            children: [
              const LalangHero(
                showBack: true,
                title: Text('Buat Kabar Lapak'),
              ),
              ElevatedFormCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.fieldFill,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _lapak.name,
                              style: const TextStyle(
                                fontSize: AppText.button,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _lapakSubtitle,
                              style: const TextStyle(
                                fontSize: AppText.caption,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_canPublish) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'Kabar hanya bisa diterbitkan untuk lapak yang sudah '
                            'disetujui. Kamu tetap bisa menulis dan melihat '
                            'pratinjaunya.',
                            style: TextStyle(
                              fontSize: AppText.body,
                              height: 1.4,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      _FieldHeader(
                        label: 'Foto barang',
                        note: '${_photos.length} dari $_maxPhotos foto',
                      ),
                      const SizedBox(height: 8),
                      PhotoUploadGrid(
                        photos: [
                          ..._photos,
                          if (_photos.length < _maxPhotos) null,
                        ],
                        onAdd: _pickPhotos,
                        onRemove: (i) => setState(() => _photos.removeAt(i)),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Maksimal 5 foto. Foto otomatis dikecilkan di bawah 1 MB.',
                        style: TextStyle(
                          fontSize: AppText.caption,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      AppTextField(
                        label: 'Judul kabar',
                        hint: 'Contoh: Stok telur baru',
                        controller: _title,
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final err = Validators.required(v, field: 'Judul kabar');
                          if (err != null) return err;
                          if (v!.trim().length > 80) return 'Maksimal 80 karakter';
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      ValueListenableBuilder(
                        valueListenable: _body,
                        builder: (_, value, __) => _FieldHeader(
                          label: 'Isi kabar',
                          note: '${value.text.trim().length} / $_maxBody',
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        hint: 'Ceritakan stok baru, promo, atau info lainnya',
                        controller: _body,
                        keyboardType: TextInputType.multiline,
                        minLines: 4,
                        maxLines: 7,
                        validator: (v) {
                          final err = Validators.required(v, field: 'Isi kabar');
                          if (err != null) return err;
                          if (v!.trim().length > _maxBody) {
                            return 'Maksimal $_maxBody karakter';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: [
                    const InfoBanner(
                      title: 'Dibagikan ke pelanggan',
                      text: 'Kabar dan foto tampil di lapakmu. Notifikasi '
                          'dikirim ke pelanggan yang menyimpan lapak dan tidak '
                          'membisukan kabarnya.',
                    ),
                    if (news.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SectionCard(
                        title: 'Kabar sebelumnya',
                        child: NewsRows(news: news),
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
  }
}

/// Label isian dengan keterangan kecil di kanan (jumlah foto / huruf).
class _FieldHeader extends StatelessWidget {
  const _FieldHeader({required this.label, required this.note});

  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        Text(
          note,
          style: const TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
