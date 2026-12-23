import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/routing_service.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/config/app_defaults.dart';
import '../../../../core/session/profile_store.dart';
import '../../data/umkm_repository.dart';
import '../../models/umkm.dart';
import '../widgets/umkm_map.dart';

/// Rute dari lokasi pengguna ke lapak di peta sungguhan. Jalur dihitung lewat
/// layanan rute OpenStreetMap (jalan kaki / sepeda / mobil); jika gagal dimuat,
/// yang tampil adalah garis lurus.
class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key, required this.umkm});

  final Umkm umkm;

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  static final LatLng _sample =
      LatLng(AppDefaults.fallbackLat, AppDefaults.fallbackLon);
  static const RoutingService _service = RoutingService();

  final MapController _map = MapController();
  final Map<TravelMode, RouteResult> _cache = {};

  TravelMode _mode = TravelMode.walk;
  LatLng? _origin;
  LatLng? _dest;
  String? _originNote;
  String? _error;
  RouteResult? _result;
  bool _loading = true;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    // Hitung "klik rute" untuk statistik Mitra (bukan dari Mitra/admin sendiri).
    final role = ProfileStore.instance.role;
    if (role != 'mitra' && role != 'admin') {
      UmkmRepository.track(widget.umkm.id, 'route');
    }
    _init();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  LatLng? _destinationOf(Umkm u) {
    if (u.latitude != null && u.longitude != null) {
      return LatLng(u.latitude!, u.longitude!);
    }
    return null;
  }

  Future<void> _init() async {
    final dest = _destinationOf(widget.umkm);
    if (dest == null) {
      setState(() {
        _loading = false;
        _error = 'Lokasi usaha ini belum tersedia di peta.';
      });
      return;
    }
    _dest = dest;

    LatLng? origin;
    String? note;

    final last = LocationStore.instance.last;
    if (last != null) {
      origin = LatLng(last.latitude, last.longitude);
    } else {
      final result = await const LocationService().getCurrentLocation();
      if (!mounted) return;
      if (result is LocationSuccess) {
        origin = LatLng(result.location.latitude, result.location.longitude);
      } else {
        origin = _sample;
        note = 'Lokasi belum aktif, jadi rute dihitung dari titik pusat '
            '(${AppDefaults.fallbackPlace}).';
      }
    }

    setState(() {
      _origin = origin;
      _originNote = note;
    });
    await _load(_mode);
  }

  Future<void> _load(TravelMode mode) async {
    final origin = _origin;
    final dest = _dest;
    if (origin == null || dest == null) return;

    final cached = _cache[mode];
    if (cached != null) {
      setState(() {
        _result = cached;
        _loading = false;
      });
      _fit(cached.points);
      return;
    }

    setState(() => _loading = true);
    final result = await _service.route(origin, dest, mode);
    if (!mounted) return;
    _cache[mode] = result;
    if (_mode != mode) return; // pengguna sudah pindah moda

    setState(() {
      _result = result;
      _loading = false;
    });
    _fit(result.points);
  }

  void _fit(List<LatLng> points) {
    if (!_mapReady || points.isEmpty) return;
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(56),
        maxZoom: 17,
      ),
    );
  }

  void _onMapReady() {
    _mapReady = true;
    final r = _result;
    if (r != null) _fit(r.points);
  }

  void _setMode(TravelMode mode) {
    setState(() => _mode = mode);
    _load(mode);
  }

  @override
  Widget build(BuildContext context) {
    final umkm = widget.umkm;
    final result = _result;
    final dest = _dest;

    final minutes =
        result == null ? 0 : (result.durationSeconds / 60).round().clamp(1, 99999);
    final distance =
        result == null ? '' : Formatters.meters(result.distanceMeters.round());

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          ScreenHeader(
            showBack: true,
            title: 'Rute',
            subtitle: 'Menuju ${umkm.name}',
            trailing: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.pin_drop_outlined,
                  color: AppColors.primary),
            ),
          ),
          Expanded(
            flex: 9,
            child: UmkmMap(
              controller: _map,
              initialCenter: _origin ?? dest ?? _sample,
              initialZoom: 15,
              userPosition: _origin,
              markers: [
                if (dest != null)
                  UmkmMapMarker(
                    id: 'dest',
                    icon: umkm.category.icon,
                    iconUrl: umkm.category.iconUrl,
                    position: dest,
                    label: umkm.name,
                    selected: true,
                  ),
              ],
              routePoints: result?.points ?? const [],
              onMapReady: _onMapReady,
              onLocate: () {
                final r = _result;
                if (r != null) _fit(r.points);
              },
            ),
          ),
          Expanded(
            flex: 11,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pilihan moda
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F6FB),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          for (final m in TravelMode.values)
                            Expanded(
                              child: _ModeTab(
                                mode: m,
                                selected: m == _mode,
                                onTap: () => _setMode(m),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_error != null)
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.error,
                        ),
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    _loading ? 'Menghitung…' : '$minutes menit',
                                    style: const TextStyle(
                                      fontSize: 38,
                                      height: 1.1,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _loading
                                      ? 'Mencari jalur terbaik'
                                      : (result?.isFallback ?? false)
                                          ? '$distance garis lurus'
                                          : '$distance melalui jalan',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              _mode.chip,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (_originNote != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warningLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _originNote!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Asal & tujuan
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F7FC),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 6, left: 4),
                                child: Icon(Icons.circle,
                                    size: 10, color: AppColors.primary),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Lokasi kamu',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _originNote != null
                                          ? 'Titik contoh · Coblong, Bandung'
                                          : _origin == null
                                              ? 'Mencari lokasi…'
                                              : '${_origin!.latitude.toStringAsFixed(4)}, '
                                                  '${_origin!.longitude.toStringAsFixed(4)} · titik awal pelanggan',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 22, color: AppColors.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      umkm.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      umkm.address ?? 'Alamat belum tersedia',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      (result?.isFallback ?? false)
                          ? 'Rute jalan belum bisa dimuat, jadi ditampilkan '
                              'garis lurus. Periksa koneksi internet lalu coba '
                              'ganti moda perjalanan.'
                          : 'Rute dihitung dari data OpenStreetMap; waktu '
                              'tempuh hanyalah perkiraan.',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Kembali ke hasil scan'),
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

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final TravelMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 46,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(mode.icon, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                mode.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
