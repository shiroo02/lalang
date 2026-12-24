import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/config/app_defaults.dart';
import '../../data/category_store.dart';
import '../../data/umkm_repository.dart';
import '../../models/business_category.dart';
import '../../models/umkm.dart';
import '../widgets/atur_lokasi_sheet.dart';
import '../widgets/umkm_card.dart';
import '../widgets/category_icon.dart';
import '../widgets/map_sheet_view.dart';
import '../widgets/search_pill.dart';
import '../widgets/umkm_map.dart';
import 'detail_lapak_screen.dart';
import 'route_screen.dart';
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

  /// Panel ringkas: jumlah usaha, tombol Scan Area, dan awal daftar.
  static const double _sheetFraction = 0.28;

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
        if (!_umkmById.containsKey(_selectedId)) _selectedId = null;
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

  void _select(String id, LatLng position) {
    setState(() => _selectedId = id);
    MapSheetView.showPin(
      _map,
      position,
      sheetFraction: _sheetFraction,
      topInset: MediaQuery.paddingOf(context).top + 110, // kolom cari + lokasi
    );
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
          onTap: () => _select(u.id, LatLng(lat, lon)),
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

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final user = _user;
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: MapSheetView(
        sheetFraction: _sheetFraction,
        focusKey: _selectedId,
        map: UmkmMap(
          controller: _map,
          initialCenter: _initialCenter,
          userPosition:
              user == null ? null : LatLng(user.latitude, user.longitude),
          markers: _markers,
          onMapReady: _onMapReady,
          onLocate: _onLocate,
          onTap: () => setState(() => _selectedId = null),
          overlay: _buildOverlay(),
          controlsTop: top + 76,
          bottomInset: MapSheetView.overlap,
        ),
        top: Padding(
          padding: EdgeInsets.fromLTRB(20, top + 14, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SearchPill(),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 52), // tombol zoom
                child: _MapChip(
                  icon: Icons.location_on_outlined,
                  label: user == null
                      ? AppDefaults.fallbackPlace
                      : LocationStore.instance.label,
                  trailingIcon: Icons.keyboard_arrow_down,
                  onTap: _changeLocation,
                ),
              ),
            ],
          ),
        ),
        children: [
          if (selected != null) ...[
            UmkmCard.highlighted(
              umkm: selected,
              onTap: () => _push(DetailLapakScreen(umkm: selected)),
              onRouteTap: () => _push(RouteScreen(umkm: selected)),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                child: _umkms.isNotEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_umkms.length} usaha di sekitarmu',
                            style: const TextStyle(
                              fontSize: AppText.button,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                          Text(
                            // Sama dengan batas server.
                            'Radius ${SessionStore.instance.isLoggedIn ? '10 km' : Formatters.meters(GuestLimits.scanRadiusMeters)}',
                            style: const TextStyle(
                              fontSize: AppText.caption,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        _loadingData
                            ? 'Mencari lapak di sekitarmu...'
                            : (_dataError ??
                                (_user == null
                                    ? 'Aktifkan lokasi untuk melihat lapak di sekitarmu.'
                                    : 'Belum ada lapak di sekitar lokasi ini.')),
                        style: const TextStyle(
                          fontSize: AppText.body,
                          color: AppColors.textSecondary,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _push(const ScanAreaScreen()),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.radar, size: 18),
                label: const Text('Scan Area'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_umkms.isNotEmpty) ...[
            for (final u in _umkms)
              if (u.id != _selectedId)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: UmkmCard.row(
                    umkm: u,
                    onTap: () => _push(DetailLapakScreen(umkm: u)),
                  ),
                ),
            const SizedBox(height: 10),
          ],
          const _PanelHeading(
            title: 'Kenali usaha di sekitarmu',
            note: 'Jenis usaha',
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
                      style:
                          const TextStyle(fontSize: AppText.caption, color: AppColors.navy),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelHeading extends StatelessWidget {
  const _PanelHeading({required this.title, required this.note});

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: AppText.section,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          note,
          style: const TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({
    required this.icon,
    required this.label,
    this.onTap,
    this.loading = false,
    this.trailingIcon,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? trailingIcon;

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
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 18, color: AppColors.navy),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
