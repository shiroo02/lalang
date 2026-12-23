import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/lalang_logo_mark.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/config/app_defaults.dart';
import '../../data/category_store.dart';
import '../../data/umkm_repository.dart';
import '../../models/business_category.dart';
import '../../models/umkm.dart';
import '../widgets/atur_lokasi_sheet.dart';
import '../widgets/umkm_card.dart';
import '../widgets/category_icon.dart';
import '../widgets/umkm_map.dart';
import 'detail_lapak_screen.dart';
import 'scan_area_screen.dart';

/// Tab "Jelajahi": peta usaha di sekitar + tombol Scan Area.
class JelajahiScreen extends StatefulWidget {
  const JelajahiScreen({super.key});

  @override
  State<JelajahiScreen> createState() => _JelajahiScreenState();
}

class _JelajahiScreenState extends State<JelajahiScreen> {
  /// Tampilan awal peta sebelum lokasi pengguna diketahui.
  static final LatLng _initialCenter =
      LatLng(AppDefaults.fallbackLat, AppDefaults.fallbackLon);

  /// Legenda mengikuti kategori aktif dari database.
  List<BusinessCategory> get _legend => CategoryStore.instance.all;

  final MapController _map = MapController();
  final _locationService = const LocationService();
  Map<String, Umkm> _umkmById = const {};
  List<Umkm> _umkms = const [];
  bool _loadingData = false;
  String? _dataError;

  UserLocation? _user;
  bool _locating = true;
  bool _mapReady = false;
  LatLng? _pendingCenter;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    CategoryStore.instance.addListener(_onCategories);
    CategoryStore.instance.load();
    LocationStore.instance.addListener(_onLocation);
    // Titik pilihan pengguna tidak ditimpa GPS.
    if (LocationStore.instance.last?.isManual ?? false) {
      _onLocation();
    } else {
      _resolveLocation();
    }
  }

  void _onLocation() {
    final location = LocationStore.instance.last;
    if (!mounted || location == null || identical(location, _user)) return;
    setState(() {
      _user = location;
      _locating = false;
    });
    _moveTo(LatLng(location.latitude, location.longitude));
    _loadNearby();
  }
  void _onCategories() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CategoryStore.instance.removeListener(_onCategories);
    LocationStore.instance.removeListener(_onLocation);
    _map.dispose();
    super.dispose();
  }

  // ---------- peta ----------

  void _onMapReady() {
    _mapReady = true;
    final pending = _pendingCenter;
    if (pending != null) {
      _map.move(pending, 15);
      _pendingCenter = null;
    }
  }

  void _moveTo(LatLng point, {double zoom = 15}) {
    if (_mapReady) {
      _map.move(point, zoom);
    } else {
      _pendingCenter = point;
    }
  }

  // ---------- lokasi ----------

  Future<void> _resolveLocation({bool openSettingsOnFailure = false}) async {
    setState(() => _locating = true);

    final result = await _locationService.getCurrentLocation();
    if (!mounted) return;

    switch (result) {
      case LocationSuccess():
        setState(() => _locating = false); // titiknya masuk lewat _onLocation
      case LocationError(:final failure):
        setState(() => _locating = false);
        if (openSettingsOnFailure) {
          if (failure == LocationFailure.serviceDisabled) {
            await _locationService.openLocationSettings();
          } else if (failure == LocationFailure.permissionDeniedForever) {
            await _locationService.openAppSettings();
          }
        }
    }
  }

  void _onLocate() {
    final u = _user;
    if (u != null) {
      _moveTo(LatLng(u.latitude, u.longitude));
    } else {
      _resolveLocation(openSettingsOnFailure: true);
    }
  }

  Future<void> _changeLocation() => AturLokasiSheet.show(context);

  // ---------- data ----------

  /// Memuat lapak di sekitar lokasi pengguna dari server (radius maks. 10 km;
  /// tamu 1 km — dibatasi di server).
  Future<void> _loadNearby() async {
    final u = _user;
    if (u == null) return;
    setState(() {
      _loadingData = true;
      _dataError = null;
    });
    try {
      final list = await UmkmRepository.nearby(
        lat: u.latitude,
        lon: u.longitude,
        radiusM: 10000,
      );
      if (!mounted) return;
      setState(() {
        _umkms = list;
        _umkmById = {for (final x in list) x.id: x};
        if (!_umkmById.containsKey(_selectedId)) {
          _selectedId = list.isEmpty ? null : list.first.id;
        }
        _loadingData = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingData = false;
        _dataError = AuthService.messageFor(e);
      });
    }
  }

  /// Lapak terpilih (jarak sudah dihitung server), atau null jika belum ada.
  Umkm? get _selected {
    final id = _selectedId;
    return id == null ? null : _umkmById[id];
  }

  List<UmkmMapMarker> get _markers {
    final list = <UmkmMapMarker>[];
    for (final u in _umkms) {
      final lat = u.latitude;
      final lon = u.longitude;
      if (lat == null || lon == null) continue;
      final selected = u.id == _selectedId;
      list.add(
        UmkmMapMarker(
          id: u.id,
          icon: u.category.icon,
          iconUrl: u.category.iconUrl,
          position: LatLng(lat, lon),
          selected: selected,
          label: selected ? u.name : null,
          onTap: () => setState(() => _selectedId = u.id),
        ),
      );
    }
    return list;
  }

  Widget? _buildOverlay() {
    if (_locating) {
      return const _MapChip(
        icon: Icons.my_location,
        label: 'Mencari lokasimu...',
        loading: true,
      );
    }
    if (_user != null) return null;

    return _MapChip(
      icon: Icons.location_disabled_outlined,
      label: 'Lokasi belum aktif · Aktifkan',
      onTap: () => _resolveLocation(openSettingsOnFailure: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxPanel = MediaQuery.sizeOf(context).height * 0.5;
    final selected = _selected;
    final user = _user;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          ScreenHeader(
            title: 'Jelajahi',
            subtitle: _user == null
                ? AppDefaults.fallbackPlace
                : LocationStore.instance.label,
            leading: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _changeLocation,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.location_on_outlined,
                      color: AppColors.primary),
                ),
              ),
            ),
            trailing: const LalangLogoMark(),
          ),
          Expanded(
            child: UmkmMap(
              controller: _map,
              initialCenter: _initialCenter,
              userPosition:
                  user == null ? null : LatLng(user.latitude, user.longitude),
              markers: _markers,
              onMapReady: _onMapReady,
              onLocate: _onLocate,
              overlay: _buildOverlay(),
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.white,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxPanel),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kenali usaha di sekitarmu',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          'Jenis usaha',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        for (final c in _legend)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CategoryIcon(c, size: 18, color: AppColors.primary),
                              const SizedBox(width: 5),
                              Text(
                                c.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (selected != null)
                      UmkmCard.row(
                        umkm: selected,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailLapakScreen(umkm: selected),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          _loadingData
                              ? 'Mencari lapak di sekitarmu...'
                              : (_dataError ??
                                  (_user == null
                                      ? 'Aktifkan lokasi untuk melihat lapak di sekitarmu.'
                                      : 'Belum ada lapak di sekitar lokasi ini.')),
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Scan Area',
                      leadingIcon: Icons.radar,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScanAreaScreen(),
                        ),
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

class _MapChip extends StatelessWidget {
  const _MapChip({
    required this.icon,
    required this.label,
    this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
