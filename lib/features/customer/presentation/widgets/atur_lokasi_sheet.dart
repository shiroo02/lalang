import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../mitra/presentation/screens/pick_location_screen.dart';
import '../../data/discovery_store.dart';

/// Bottom sheet "Atur Lokasi Kamu": lokasi GPS atau titik pilihan di peta.
/// Hasilnya masuk ke [LocationStore] dan daftar lapak dimuat ulang.
class AturLokasiSheet extends StatefulWidget {
  const AturLokasiSheet({super.key});

  static Future<void> show(BuildContext context) async {
    final changed = await AppSheet.show<bool>(context, const AturLokasiSheet());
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
    return AppSheet(
      title: 'Atur Lokasi Kamu',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PrimaryButton(
            label: 'Gunakan Lokasi Saat Ini',
            leadingIcon: Icons.my_location,
            trailingIcon: Icons.arrow_forward,
            isLoading: _loading,
            onPressed: _useCurrentLocation,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                fontSize: AppText.body,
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
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(child: Divider(color: AppColors.border)),
            ],
          ),
          const SizedBox(height: 18),
          SecondaryButton(
            label: 'Pilih Titik di Peta',
            leadingIcon: Icons.map_outlined,
            onPressed: _loading ? null : _pickOnMap,
          ),
        ],
      ),
    );
  }
}
