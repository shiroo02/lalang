import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../mitra/presentation/screens/pick_location_screen.dart';
import '../../data/discovery_store.dart';

/// Bottom sheet "Atur Lokasi Kamu": lokasi GPS atau titik pilihan di peta.
/// Hasilnya masuk ke [LocationStore] dan daftar lapak dimuat ulang.
class AturLokasiSheet extends StatefulWidget {
  const AturLokasiSheet({super.key});

  static Future<void> show(BuildContext context) async {
    final changed = await showModalBottomSheet<bool>(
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
    if (changed == true) DiscoveryStore.instance.refresh();
  }

  @override
  State<AturLokasiSheet> createState() => _AturLokasiSheetState();
}

class _AturLokasiSheetState extends State<AturLokasiSheet> {
  final _service = const LocationService();

  bool _loading = false;
  String? _error;
  LocationFailure? _failure;

  Future<void> _useCurrentLocation() async {
    setState(() {
      _loading = true;
      _error = null;
      _failure = null;
    });

    final result = await _service.getCurrentLocation();
    if (!mounted) return;

    switch (result) {
      case LocationSuccess():
        Navigator.pop(context, true);
      case LocationError(:final failure, :final message):
        setState(() {
          _loading = false;
          _failure = failure;
          _error = message;
        });
    }
  }

  Future<void> _pickOnMap() async {
    final point = await PickLocationScreen.pickSearchPoint(context);
    if (point != null && mounted) Navigator.pop(context, true);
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
              SizedBox(
                width: double.infinity,
                height: 60,
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _pickOnMap,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Pilih Titik di Peta'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
