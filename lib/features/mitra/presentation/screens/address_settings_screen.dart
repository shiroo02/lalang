import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/config/app_defaults.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/location_preview_map.dart';
import '../widgets/section_card.dart';
import 'pick_location_screen.dart';

/// Alamat & titik lokasi bawaan Mitra: dipakai sebagai titik awal saat
/// menambah lapak baru.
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
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: 'Simpan',
          trailingIcon: Icons.check,
          isLoading: _saving,
          onPressed: _save,
        ),
      ),
      body: HeroBody(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const LalangHero(
                  showBack: true,
                  title: Text('Alamat & Titik Lokasi'),
                  subtitle: 'Titik awal lapak baru',
                ),
                ElevatedFormCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Titik Lokasi Bawaan',
                        style: TextStyle(
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LocationPreviewMap(point: _point, onTap: _pickLocation),
                      const SizedBox(height: 12),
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
                                fontSize: AppText.caption,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Column(
                    children: [
                      SectionCard(
                        child: AppTextField(
                          label: 'Alamat Bawaan',
                          hint: 'Contoh: Jl. Sekeloa No. 12',
                          controller: _address,
                          keyboardType: TextInputType.streetAddress,
                          minLines: 3,
                          maxLines: 5,
                          validator: (v) =>
                              Validators.required(v, field: 'Alamat'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const InfoBanner(
                        text: 'Alamat dan titik ini dipakai sebagai titik awal '
                            'saat kamu menambah lapak baru. Masing-masing lapak '
                            'tetap bisa punya titik sendiri.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
