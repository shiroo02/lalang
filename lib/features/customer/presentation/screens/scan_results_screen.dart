import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../models/scan_params.dart';
import '../../models/umkm.dart';
import '../widgets/scan_empty_view.dart';
import '../widgets/scan_filter_chips.dart';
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
  static const double _sheetFraction = 0.44;

  late final List<Umkm> _results = widget.results;
  late String? _selectedId = _results.isEmpty ? null : _results.first.id;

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
        padding: const EdgeInsets.fromLTRB(36, 72, 36, 36),
      ),
    );
  }

  void _select(Umkm u) => setState(() => _selectedId = u.id);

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
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          ScreenHeader(
            showBack: true,
            title: 'Hasil Scan',
            subtitle: isEmpty
                ? 'Lalang · Di sekitar lokasimu'
                : 'Selesai · Di sekitar lokasimu',
            trailing: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.pin_drop_outlined, color: AppColors.primary),
            ),
          ),

          // Ringkasan filter
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        params.summary,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    if (!isEmpty)
                      InkWell(
                        onTap: _back,
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                          child: Text(
                            'Ubah filter',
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
                const SizedBox(height: 10),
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
    final selected = _results.firstWhere((u) => u.id == _selectedId);
    final others = _results.where((u) => u.id != selected.id).toList();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return LayoutBuilder(
      builder: (context, c) {
        final mapHeight = c.maxHeight * (1 - _sheetFraction) + 24;

        return Stack(
          children: [
            // Peta (placeholder) di bagian atas
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: mapHeight,
              child: UmkmMap(
                controller: _map,
                initialCenter: LatLng(params.userLat, params.userLon),
                initialZoom: 15,
                userPosition: LatLng(params.userLat, params.userLon),
                radiusCenter: LatLng(params.userLat, params.userLon),
                radiusMeters: params.radiusMeters.toDouble(),
                markers: [
                  for (final u in _results)
                    if (u.latitude != null && u.longitude != null)
                      UmkmMapMarker(
                        id: u.id,
                        icon: u.category.icon,
                        iconUrl: u.category.iconUrl,
                        position: LatLng(u.latitude!, u.longitude!),
                        selected: u.id == selected.id,
                        label: u.id == selected.id ? u.name : null,
                        onTap: () => _select(u),
                      ),
                ],
                onMapReady: () => _fitRadius(params),
                onLocate: () => _fitRadius(params),
              ),
            ),

            // Bottom sheet daftar UMKM
            DraggableScrollableSheet(
              initialChildSize: _sheetFraction,
              minChildSize: _sheetFraction,
              maxChildSize: 0.95,
              builder: (context, controller) {
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.pageBg,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(28)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: controller,
                    padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + bottomInset),
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              '${_results.length} usaha ditemukan',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const Text(
                            'Jarak terdekat',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      UmkmCard.highlighted(
                        umkm: selected,
                        onTap: () => _openDetail(selected),
                        onRouteTap: () => _openRoute(selected),
                      ),
                      const SizedBox(height: 12),
                      for (final u in others)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: UmkmCard.row(
                            umkm: u,
                            showRating: false,
                            leadingSize: 48,
                            onTap: () => _select(u),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
