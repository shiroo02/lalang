import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/session_store.dart';
import '../../data/search_history_repository.dart';
import '../../data/umkm_repository.dart';
import '../../models/umkm.dart';
import '../widgets/umkm_card.dart';
import 'detail_lapak_screen.dart';

/// Halaman pencarian: riwayat pencarian saat kolom kosong, hasil saat mengetik.
/// Mencari di antara lapak di sekitar lokasimu (data dari server).
/// Riwayat tersimpan di akun; untuk tamu hanya selama layar ini terbuka.
class CustomerSearchScreen extends StatefulWidget {
  const CustomerSearchScreen({super.key});

  @override
  State<CustomerSearchScreen> createState() => _CustomerSearchScreenState();
}

class _CustomerSearchScreenState extends State<CustomerSearchScreen> {
  final _controller = TextEditingController();
  static const int _maxHistory = 8;
  final List<String> _history = [];

  List<Umkm> _pool = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _loadPool();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (!SessionStore.instance.isLoggedIn) return;
    try {
      final saved = await SearchHistoryRepository.latest();
      if (!mounted) return;
      setState(() {
        // Pencarian yang dilakukan selagi memuat tetap di urutan atas.
        final typed = {for (final h in _history) h.toLowerCase()};
        _history.addAll(saved
            .where((h) => !typed.contains(h.toLowerCase()))
            .take(_maxHistory - _history.length));
      });
    } catch (_) {
      // Diam: riwayat hanya pelengkap, pencarian tetap berfungsi.
    }
  }

  /// Mengambil lapak di sekitar (radius maks. 10 km; tamu 1 km) sekali saja;
  /// penyaringan berdasarkan kata kunci dilakukan di perangkat.
  Future<void> _loadPool() async {
    try {
      var loc = LocationStore.instance.last;
      if (loc == null) {
        loc = await const LocationService().currentIfPermitted();
        if (loc != null) LocationStore.instance.update(loc);
      }
      if (loc == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Lokasimu belum aktif, jadi pencarian belum bisa dilakukan. '
              'Atur lokasi di Beranda atau Jelajahi.';
        });
        return;
      }
      final list = await UmkmRepository.nearby(
        lat: loc.latitude,
        lon: loc.longitude,
        radiusM: 10000,
      );
      if (!mounted) return;
      setState(() {
        _pool = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AuthService.messageFor(e);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _query => _controller.text.trim();

  List<Umkm> get _results {
    final q = _query.toLowerCase();
    final list = _pool
        .where(
          (u) =>
              u.name.toLowerCase().contains(q) ||
              u.tagline.toLowerCase().contains(q) ||
              u.category.label.toLowerCase().contains(q),
        )
        .toList();
    list.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return list;
  }

  void _submit(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    setState(() {
      _history.removeWhere((h) => h.toLowerCase() == text.toLowerCase());
      _history.insert(0, text);
      if (_history.length > _maxHistory) _history.removeLast();
    });
    if (SessionStore.instance.isLoggedIn) {
      SearchHistoryRepository.record(text).ignore();
    }
  }

  Future<void> _deleteHistory(String text) async {
    final index = _history.indexOf(text);
    setState(() => _history.removeAt(index));
    if (!SessionStore.instance.isLoggedIn) return;
    try {
      await SearchHistoryRepository.delete(text);
    } catch (e) {
      if (!mounted) return;
      setState(() => _history.insert(index.clamp(0, _history.length), text));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AuthService.messageFor(e))),
      );
    }
  }

  void _useHistory(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  OutlineInputBorder _border([double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: AppColors.primary, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  CircleIconButton.back(context, flat: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onSubmitted: _submit,
                      style: const TextStyle(fontSize: AppText.body, color: AppColors.navy),
                      decoration: InputDecoration(
                        hintText: 'Cari toko, jajanan, jasa...',
                        hintStyle: const TextStyle(
                          fontSize: AppText.body,
                          color: AppColors.textSecondary,
                        ),
                        prefixIcon:
                            const Icon(Icons.search, color: AppColors.primary),
                        filled: true,
                        fillColor: AppColors.fieldFill,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: _border(),
                        enabledBorder: _border(),
                        focusedBorder: _border(1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _query.isEmpty
                  ? _buildHistory()
                  : _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            )
                          : _buildResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistory() {
    if (_history.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada riwayat pencarian.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'Pencarian Terakhir',
            style: TextStyle(
              fontSize: AppText.button,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        for (final (i, h) in List<String>.of(_history).indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          InkWell(
            onTap: () => _useHistory(h),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.history,
                      size: 20, color: AppColors.textSecondary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      h,
                      style: const TextStyle(
                        fontSize: AppText.body,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    onPressed: () => _deleteHistory(h),
                    icon: const Icon(Icons.close,
                        size: 20, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResults() {
    final results = _results;
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Tidak ada hasil untuk "$_query".',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        for (final u in results)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: UmkmCard.row(
              umkm: u,
              onTap: () {
                _submit(_query);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DetailLapakScreen(umkm: u)),
                );
              },
            ),
          ),
      ],
    );
  }
}
