import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Bottom sheet "Atur Lokasi Kamu". Mengembalikan nama lokasi (String) atau
/// null jika ditutup.
/// Pakai: `final name = await AturLokasiSheet.show(context);`
class AturLokasiSheet extends StatefulWidget {
  const AturLokasiSheet({super.key});

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => const AturLokasiSheet(),
    );
  }

  @override
  State<AturLokasiSheet> createState() => _AturLokasiSheetState();
}

class _AturLokasiSheetState extends State<AturLokasiSheet> {
  final _service = const LocationService();
  final _searchController = TextEditingController();

  bool _loading = false;
  String? _error;
  LocationFailure? _failure;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _loading = true;
      _error = null;
      _failure = null;
    });

    final result = await _service.getCurrentLocation();
    if (!mounted) return;

    switch (result) {
      case LocationSuccess(:final location):
        // Simpan agar Beranda, Jelajahi, dan Scan Area memakai lokasi ini.
        LocationStore.instance.update(location);
        // TODO: reverse geocoding (kelurahan/kecamatan) dari koordinat.
        Navigator.pop(context, 'Lokasi saat ini');
      case LocationError(:final failure, :final message):
        setState(() {
          _loading = false;
          _failure = failure;
          _error = message;
        });
    }
  }

  void _submitSearch(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    // TODO: implement backend — geocoding alamat / nama jalan.
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 22),
              const Text(
                'Atur Lokasi Kamu',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 18),
              Material(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _loading ? null : _useCurrentLocation,
                  child: SizedBox(
                    height: 60,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          if (_loading)
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          else
                            const Icon(Icons.my_location,
                                color: AppColors.primary, size: 24),
                          const SizedBox(width: 14),
                          const Text(
                            'Gunakan Lokasi Saat Ini',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.error,
                  ),
                ),
                if (_failure == LocationFailure.serviceDisabled ||
                    _failure == LocationFailure.permissionDeniedForever)
                  TextButton(
                    onPressed: () {
                      if (_failure == LocationFailure.serviceDisabled) {
                        _service.openLocationSettings();
                      } else {
                        _service.openAppSettings();
                      }
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                      alignment: Alignment.centerLeft,
                    ),
                    child: Text(
                      _failure == LocationFailure.serviceDisabled
                          ? 'Buka pengaturan GPS'
                          : 'Buka pengaturan aplikasi',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
              const SizedBox(height: 18),
              const Row(
                children: [
                  Expanded(child: Divider(color: AppColors.border)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'atau',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.border)),
                ],
              ),
              const SizedBox(height: 18),
              AppTextField(
                controller: _searchController,
                hint: 'Cari alamat atau nama jalan...',
                prefixIcon: Icons.location_on_outlined,
                textInputAction: TextInputAction.search,
                onFieldSubmitted: _submitSearch,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
