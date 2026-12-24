import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../../core/lbs/location_service.dart';
import '../../data/umkm_repository.dart';
import '../../models/home_category.dart';
import '../../models/umkm.dart';
import '../widgets/umkm_card.dart';
import 'customer_search_screen.dart';
import 'detail_lapak_screen.dart';

/// Daftar lengkap satu kelompok (Toko / UMKM / Jasa), dibuka dari tombol
/// kategori dan tombol "Lihat semua" di Home. Urut dari yang terdekat.
/// Data dari server (RPC `nearby_lapak`, radius maks. 10 km; tamu 1 km).
class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key, required this.category});

  final HomeCategory category;

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  /// null = "Semua"
  String? _filterId;

  List<Umkm> _all = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Memuat lapak di sekitar lokasi pengguna dari server.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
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
          _error = 'Lokasimu belum aktif. Atur lokasi di Beranda atau '
              'Jelajahi, lalu buka kembali daftar ini.';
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
        _all = list;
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

  List<Umkm> get _items {
    final ids = widget.category.categories.map((c) => c.id).toSet();
    final list = _all
        .where(
          (u) =>
              ids.contains(u.category.id) &&
              (_filterId == null || u.category.id == _filterId),
        )
        .toList();
    list.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final items = _items;
    final hasChips = category.categories.length > 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          LalangHero(
            height: 0,
            showBack: true,
            title: Text(category.title),
            subtitle: 'Lalang · ${category.subtitle}',
            trailing: CircleIconButton(
              icon: Icons.search,
              tooltip: 'Cari',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CustomerSearchScreen()),
              ),
            ),
          ),
          if (hasChips)
            SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'Semua',
                      selected: _filterId == null,
                      onTap: () => setState(() => _filterId = null),
                    ),
                    for (final c in category.categories) ...[
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: c.label,
                        selected: _filterId == c.id,
                        onTap: () => setState(() => _filterId = c.id),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _load,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada usaha di kategori ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${items.length} usaha',
                            style: const TextStyle(
                              fontSize: AppText.section,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const Text(
                            'Jarak terdekat',
                            style: TextStyle(
                              fontSize: AppText.caption,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      for (final u in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: UmkmCard.row(
                            umkm: u,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailLapakScreen(umkm: u),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'Jarak garis lurus dari lokasimu',
                          style: TextStyle(
                            fontSize: AppText.caption,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.fieldFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppText.caption,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.navy,
          ),
        ),
      ),
    );
  }
}
