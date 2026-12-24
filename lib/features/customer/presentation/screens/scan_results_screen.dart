import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/scan_params.dart';
import '../../models/umkm.dart';
import '../widgets/scan_empty_view.dart';
import '../widgets/scan_filter_chips.dart';
import '../widgets/map_sheet_view.dart';
import '../widgets/umkm_map.dart';
import '../widgets/umkm_card.dart';
import 'detail_lapak_screen.dart';
import 'route_screen.dart';

class ScanResultsScreen extends StatefulWidget {
  const ScanResultsScreen({
    super.key,
    required this.params,
    required this.results,
  });

  final ScanParams params;

  /// Hasil dari server (sudah diurutkan dari yang terdekat).
  final List<Umkm> results;

  @override
  State<ScanResultsScreen> createState() => _ScanResultsScreenState();
}

class _ScanResultsScreenState extends State<ScanResultsScreen> {
  late final List<Umkm> _results = widget.results;
  String? _selectedId;

  /// Panel ringkas: judul dan kartu pertama; peta minimal separuh layar.
  static const double _sheetFraction = 0.35;

  final MapController _map = MapController();

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  /// Menyesuaikan kamera agar lingkaran radius scan terlihat penuh.
  void _fitRadius(ScanParams p) {
    final dLat = p.radiusMeters / 111320.0;
    final dLon =
        p.radiusMeters / (111320.0 * math.cos(p.userLat * math.pi / 180));
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(
          LatLng(p.userLat - dLat, p.userLon - dLon),
          LatLng(p.userLat + dLat, p.userLon + dLon),
        ),
        padding: const EdgeInsets.fromLTRB(36, 36, 36, 36 + MapSheetView.overlap),
      ),
    );
  }

  void _select(Umkm u) {
    setState(() => _selectedId = u.id);
    final lat = u.latitude, lon = u.longitude;
    if (lat == null || lon == null) return;
    MapSheetView.showPin(_map, LatLng(lat, lon), sheetFraction: _sheetFraction);
  }

  void _back() => Navigator.pop(context);

  void _openDetail(Umkm u) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailLapakScreen(umkm: u)),
    );
  }

  void _openRoute(Umkm u) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RouteScreen(umkm: u)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final params = widget.params;
    final isEmpty = _results.isEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          LalangHero(
            showBack: true,
            title: const Text('Hasil Scan'),
            subtitle: 'Di sekitarmu',
            trailing: isEmpty ? null : _FilterButton(onTap: _back),
          ),

          // Ringkasan filter: satu baris agar peta tetap lega.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Row(
              children: [
                StatusChip(
                  label: params.summary,
                  background: AppColors.fieldFill,
                  foreground: AppColors.navy,
                ),
                const SizedBox(width: 8),
                ScanFilterChips(categories: params.categories),
              ],
            ),
          ),

          Expanded(
            child: isEmpty
                // Hasil kosong: tombol kembali ke Scan Area (pengaturan lama
                // masih tersimpan, tinggal geser slider radius).
                ? ScanEmptyView(onEnlargeRadius: _back)
                : _buildResults(params),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(ScanParams params) {
    final selected = _results.where((u) => u.id == _selectedId).firstOrNull;
    final center = LatLng(params.userLat, params.userLon);

    return MapSheetView(
      sheetFraction: _sheetFraction,
      focusKey: _selectedId,
      map: UmkmMap(
        controller: _map,
        initialCenter: center,
        userPosition: center,
        radiusCenter: center,
        radiusMeters: params.radiusMeters.toDouble(),
        markers: [
          for (final u in _results)
            if (u.latitude != null && u.longitude != null)
              UmkmMapMarker(
                id: u.id,
                icon: u.category.icon,
                iconUrl: u.category.iconUrl,
                position: LatLng(u.latitude!, u.longitude!),
                selected: u.id == _selectedId,
                label: u.id == _selectedId ? u.name : null,
                onTap: () => _select(u),
              ),
        ],
        onMapReady: () => _fitRadius(params),
        onLocate: () => _fitRadius(params),
        onTap: () => setState(() => _selectedId = null),
        bottomInset: MapSheetView.overlap,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_results.length} usaha ditemukan',
                style: const TextStyle(
                  fontSize: AppText.section,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ),
            const Text(
              'Jarak terdekat',
              style: TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (selected != null) ...[
          UmkmCard.highlighted(
            umkm: selected,
            onTap: () => _openDetail(selected),
            onRouteTap: () => _openRoute(selected),
          ),
          const SizedBox(height: 12),
        ],
        for (final u in _results)
          if (u.id != _selectedId)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: UmkmCard.row(umkm: u, onTap: () => _select(u)),
            ),
      ],
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: AppColors.primaryDark.withValues(alpha: 0.55),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
        shape: const StadiumBorder(),
      ),
      child: const Text('Ubah filter'),
    );
  }
}
