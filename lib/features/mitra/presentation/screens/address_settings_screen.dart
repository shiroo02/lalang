import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/config/app_defaults.dart';
import '../widgets/location_preview_map.dart';
import 'pick_location_screen.dart';

/// Alamat & titik lokasi bawaan Mitra: dipakai sebagai titik awal saat
/// menambah lapak baru.
/// TODO: implement backend — simpan di profil Mitra (Supabase).
class AddressSettingsScreen extends StatefulWidget {
  const AddressSettingsScreen({super.key});

  @override
  State<AddressSettingsScreen> createState() => _AddressSettingsScreenState();
}

class _AddressSettingsScreenState extends State<AddressSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _address =
      TextEditingController(text: ProfileStore.instance.address);
  late LatLng _point;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = ProfileStore.instance;
    final last = LocationStore.instance.last;
    _point = LatLng(
      profile.defaultLat ?? last?.latitude ?? AppDefaults.fallbackLat,
      profile.defaultLon ?? last?.longitude ?? AppDefaults.fallbackLon,
    );
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => PickLocationScreen(initial: _point)),
    );
    if (result != null && mounted) setState(() => _point = result);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final error = await ProfileStore.instance.save(
      address: _address.text.trim(),
      defaultLat: _point.latitude,
      defaultLon: _point.longitude,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Alamat & titik lokasi bawaan disimpan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      bottomNavigationBar: keyboardOpen
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: PrimaryButton(
                  label: 'Simpan',
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ),
            ),
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Alamat & Titik Lokasi',
            subtitle: 'Lalang · Titik awal lapak baru',
          ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: AppColors.primary),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Alamat dan titik ini dipakai sebagai titik '
                              'awal saat kamu menambah lapak baru. Masing-'
                              'masing lapak tetap bisa punya titik sendiri.',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      label: 'Alamat Bawaan',
                      hint: 'Contoh: Jl. Sekeloa No. 12, Tapalang Barat',
                      controller: _address,
                      keyboardType: TextInputType.streetAddress,
                      minLines: 3,
                      maxLines: 5,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) => Validators.required(v, field: 'Alamat'),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Titik Lokasi Bawaan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LocationPreviewMap(point: _point, onTap: _pickLocation),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 18, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Titik: ${_point.latitude.toStringAsFixed(5)}, '
                            '${_point.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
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
