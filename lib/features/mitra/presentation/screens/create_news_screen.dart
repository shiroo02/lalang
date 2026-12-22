import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/centered_header.dart';
import '../../../../core/widgets/demo_label.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../news/data/news_store.dart';
import '../../../news/models/lapak_news.dart';
import '../../../news/presentation/screens/news_detail_screen.dart';
import '../../data/lapak_umkm_link.dart';
import '../../models/lapak.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../news/data/news_repository.dart';

/// "Buat Kabar Lapak": Mitra menulis judul, isi, dan foto barang, lalu
/// menerbitkannya. Pelanggan yang menyimpan lapak (dan tidak membisukannya)
/// akan menerima notifikasi.
/// TODO: implement backend — simpan kabar & foto, kirim notifikasi push.
class CreateNewsScreen extends StatefulWidget {
  const CreateNewsScreen({super.key, required this.lapak});

  final Lapak lapak;

  @override
  State<CreateNewsScreen> createState() => _CreateNewsScreenState();
}

class _CreateNewsScreenState extends State<CreateNewsScreen> {
  static const int _maxPhotos = 5;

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
    final String state;
    switch (_lapak.status) {
      case LapakStatus.approved:
        state = _lapak.isOpen ? 'Lapak aktif' : 'Lapak tutup';
      case LapakStatus.pending:
        state = 'Menunggu verifikasi';
      case LapakStatus.rejected:
        state = 'Verifikasi ditolak';
    }
    final type = _lapak.type == LapakType.fixed ? 'Lokasi tetap' : 'Mode keliling';
    return '$state · $type';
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
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      bottomNavigationBar: keyboardOpen
          ? null
          : Container(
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
                          onPressed: _preview,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Pratinjau'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Terbitkan Kabar',
                        height: 54,
                        isLoading: _busy,
                        onPressed: _canPublish ? _publish : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: Column(
        children: [
          const CenteredHeader(title: 'Buat Kabar Lapak'),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DemoLabel('Mitra · Contoh kabar'),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _lapak.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _lapakSubtitle,
                            style: const TextStyle(
                              fontSize: 13,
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
                            fontSize: 13,
                            height: 1.4,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    AppTextField(
                      label: 'Judul kabar',
                      hint: 'Contoh: Stok beras & telur baru datang',
                      controller: _title,
                      textInputAction: TextInputAction.next,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) {
                        final err = Validators.required(v, field: 'Judul kabar');
                        if (err != null) return err;
                        if (v!.trim().length > 80) return 'Maksimal 80 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    AppTextField(
                      label: 'Isi kabar',
                      hint: 'Ceritakan stok baru, promo, atau info lainnya',
                      controller: _body,
                      keyboardType: TextInputType.multiline,
                      minLines: 4,
                      maxLines: 7,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) {
                        final err = Validators.required(v, field: 'Isi kabar');
                        if (err != null) return err;
                        if (v!.trim().length > 500) return 'Maksimal 500 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Foto barang',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          '${_photos.length} dari $_maxPhotos foto',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, c) {
                        final w = (c.maxWidth - 24) / 3;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 14,
                          children: [
                            for (var i = 0; i < _photos.length; i++)
                              SizedBox(
                                width: w,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    PhotoThumb(
                                      bytes: _photos[i],
                                      width: w,
                                      height: w,
                                      radius: 20,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Text(
                                          i == 0 ? 'Sampul' : 'Foto ${i + 1}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const Text(
                                          ' · ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => setState(
                                            () => _photos.removeAt(i),
                                          ),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 4,
                                            ),
                                            child: Text(
                                              'Hapus',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            if (_photos.length < _maxPhotos)
                              GestureDetector(
                                onTap: _pickPhotos,
                                child: Container(
                                  width: w,
                                  height: w,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add,
                                          size: 28, color: AppColors.primary),
                                      SizedBox(height: 6),
                                      Text(
                                        'Tambah foto',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Maksimal 5 foto, ukuran maks 2 MB/foto.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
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
                            'Dibagikan ke pelanggan',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Kabar dan foto tampil di lapakmu. Notifikasi '
                            'dikirim ke pelanggan yang menyimpan lapak dan '
                            'tidak membisukan kabarnya.',
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
