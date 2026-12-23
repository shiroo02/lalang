import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../auth/models/user_role.dart';
import '../../../../core/config/app_defaults.dart';
import '../../data/lapak_store.dart';
import '../../models/business_type.dart';
import '../../models/day_schedule.dart';
import '../../models/lapak.dart';
import '../widgets/location_preview_map.dart';
import '../widgets/operating_hours_card.dart';
import '../widgets/photo_upload_grid.dart';
import 'pick_location_screen.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../data/category_repository.dart';
import '../../data/lapak_repository.dart';

/// Form Tambah Detail Lapak. Dengan [initial] berfungsi sebagai Edit Lapak.
class AddLapakScreen extends StatefulWidget {
  const AddLapakScreen({
    super.key,
    this.draftNumber = 1,
    this.type = BusinessType.fixed,
    this.initial,
    this.fromRegistration = false,
    this.focusPhotos = false,
    this.focusHours = false,
  });

  /// Urutan lapak yang sedang dibuat ("Draf · Lapak ke-3").
  final int draftNumber;

  /// Jenis lapak baru (toko tetap / keliling). Diabaikan saat edit.
  final BusinessType type;

  /// Lapak yang diedit (null = lapak baru).
  final Lapak? initial;

  /// `true` jika dibuka dari pendaftaran Mitra: setelah diajukan, langsung
  /// masuk ke aplikasi Mitra.
  final bool fromRegistration;

  /// Gulir otomatis ke bagian foto (dari banner "verifikasi ditolak").
  final bool focusPhotos;

  /// Gulir otomatis ke bagian jam operasional.
  final bool focusHours;

  @override
  State<AddLapakScreen> createState() => _AddLapakScreenState();
}

class _AddLapakScreenState extends State<AddLapakScreen> {
  static const int _maxPhotos = 5;

  final _formKey = GlobalKey<FormState>();
  final _photoSectionKey = GlobalKey();
  final _hoursKey = GlobalKey();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _waController = TextEditingController();
  final _minController = TextEditingController();
  final _maxController = TextEditingController();

  String? _category;
  List<CategoryOption> _categoryOptions = const [];
  bool _categoriesLoading = true;
  String? _categoriesError;
  bool _saving = false;
  late List<DaySchedule> _schedule;
  late List<Object?> _photos;
  late LatLng _point;

  bool get _isEdit => widget.initial != null;

  /// Kategori aktif dari server (dikelola admin).
  List<String> get _allCategories => [for (final c in _categoryOptions) c.name];

  String? get _categoryId {
    for (final c in _categoryOptions) {
      if (c.name == _category) return c.id;
    }
    return null;
  }

  Future<void> _loadCategories() async {
    try {
      final options = await CategoryRepository.fetchActive();
      if (!mounted) return;
      final init = widget.initial;
      setState(() {
        _categoryOptions = options;
        // Kategori lama yang sudah dinonaktifkan admin: pengguna memilih ulang.
        if (init != null && options.any((c) => c.name == init.category)) {
          _category = init.category;
        }
        _categoriesLoading = false;
        _categoriesError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _categoriesError = AuthService.messageFor(e);
        _categoriesLoading = false;
      });
    }
  }

  static List<DaySchedule> _defaultSchedule() => [
        for (final d in const [
          'Senin',
          'Selasa',
          'Rabu',
          'Kamis',
          'Jumat',
          'Sabtu',
          'Minggu',
        ])
          DaySchedule(name: d, active: d != 'Minggu'),
      ];

  static String _fmtPrice(int? v) =>
      v == null ? '' : Formatters.rupiah(v).replaceFirst('Rp ', '');

  @override
  void initState() {
    super.initState();
    _loadCategories();

    final init = widget.initial;
    _schedule = (init != null && init.schedule.isNotEmpty)
        ? List.of(init.schedule)
        : _defaultSchedule();

    // Foto tersimpan (path) lebih dulu, lalu foto baru yang belum diunggah.
    final existing = <Object>[...?init?.photoPaths, ...?init?.photos];
    _photos = [
      for (var i = 0; i < _maxPhotos; i++)
        i < existing.length ? existing[i] : null,
    ];

    // Titik awal: titik lapak → lokasi bawaan Mitra → lokasi terakhir → pusat wilayah.
    final loc = LocationStore.instance.last;
    final profile = ProfileStore.instance;
    _point = LatLng(
      init?.latitude ??
          profile.defaultLat ??
          loc?.latitude ??
          AppDefaults.fallbackLat,
      init?.longitude ??
          profile.defaultLon ??
          loc?.longitude ??
          AppDefaults.fallbackLon,
    );

    if (init != null) {
      _nameController.text = init.name;
      _descController.text = init.description;
      _waController.text = init.whatsapp;
      _minController.text = _fmtPrice(init.priceMin);
      _maxController.text = _fmtPrice(init.priceMax);
    }

    if (widget.focusPhotos || widget.focusHours) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx =
            (widget.focusHours ? _hoursKey : _photoSectionKey).currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _waController.dispose();
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickTime(int index, bool isOpen) async {
    final day = _schedule[index];
    final picked = await showTimePicker(
      context: context,
      initialTime: isOpen ? day.open : day.close,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    final open = isOpen ? picked : day.open;
    final close = isOpen ? day.close : picked;
    if (_minutes(close) <= _minutes(open)) {
      _snack('Jam tutup harus setelah jam buka');
      return;
    }
    setState(() => _schedule[index] = day.copyWith(open: open, close: close));
  }

  // ---------- foto ----------

  /// Memilih foto dari galeri (bisa beberapa sekaligus) sampai slot penuh.
  /// Foto otomatis dikecilkan menjadi JPEG di bawah 1 MB.
  Future<void> _onAddPhoto() async {
    final free = _photos.where((p) => p == null).length;
    if (free == 0) {
      _snack('Maksimal $_maxPhotos foto');
      return;
    }

    try {
      final result = await pickPhotos(free: free);
      if (!mounted) return;

      setState(() {
        for (final bytes in result.photos) {
          final slot = _photos.indexWhere((p) => p == null);
          if (slot != -1) _photos[slot] = bytes;
        }
      });
      if (result.skipped > 0) {
        _snack('${result.skipped} foto dilewati karena tidak bisa diproses');
      }
    } catch (_) {
      if (mounted) _snack('Galeri tidak bisa dibuka. Coba lagi.');
    }
  }

  void _onRemovePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
      _photos.add(null); // slot terisi selalu rapat di depan
    });
  }

  // ---------- titik peta ----------

  Future<void> _pickLocation() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => PickLocationScreen(initial: _point)),
    );
    if (result != null && mounted) setState(() => _point = result);
  }

  // ---------- simpan ----------

  String get _submitLabel {
    final init = widget.initial;
    if (init == null) return 'Simpan & Ajukan Verifikasi';
    if (init.status == LapakStatus.rejected) return 'Simpan & Ajukan Ulang';
    return 'Simpan Perubahan';
  }

  bool get _needsReview {
    final init = widget.initial;
    return init == null || init.status == LapakStatus.rejected;
  }

  Future<void> _onSubmit() async {
    if (_saving) return;
    final valid = _formKey.currentState?.validate() ?? false;
    final slots = <Object>[
      for (final p in _photos)
        if (p != null) p,
    ];
    if (slots.isEmpty) _snack('Tambahkan minimal 1 foto lapak');
    if (!valid || slots.isEmpty) return;

    final init = widget.initial;
    final input = LapakInput(
      name: _nameController.text.trim(),
      categoryId: _categoryId,
      type: init?.type ??
          (widget.type == BusinessType.fixed
              ? LapakType.fixed
              : LapakType.roaming),
      description: _descController.text.trim(),
      whatsapp: _waController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      priceMin: int.tryParse(_minController.text.replaceAll('.', '')),
      priceMax: int.tryParse(_maxController.text.replaceAll('.', '')),
      lat: _point.latitude,
      lon: _point.longitude,
      schedule: List.of(_schedule),
      slots: slots,
    );

    setState(() => _saving = true);
    try {
      // Disimpan ke server: data lapak, jam buka, dan foto (Storage). Lapak
      // baru / yang ditolak berstatus "menunggu verifikasi" di server.
      if (init == null) {
        await LapakStore.instance.create(input);
      } else {
        await LapakStore.instance.save(init, input);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(AuthService.messageFor(e));
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);

    final message = _needsReview
        ? 'Lapak diajukan untuk verifikasi'
        : 'Perubahan lapak disimpan';

    if (widget.fromRegistration) {
      // Pendaftaran selesai → masuk ke aplikasi Mitra (Lapak Saya).
      AppNavigator.enterApp(context, UserRole.provider);
    } else {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.navy,
        ),
      );

  Widget _helper(String text) => Text(
        text,
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      );

  String get _draftTitle {
    final init = widget.initial;
    if (init == null) return 'Draf · Lapak ke-${widget.draftNumber}';
    return 'Mengubah lapak';
  }

  String get _draftSubtitle {
    final init = widget.initial;
    if (init == null) return 'Belum diajukan untuk verifikasi.';
    switch (init.status) {
      case LapakStatus.approved:
        return 'Lapak sudah disetujui.';
      case LapakStatus.pending:
        return 'Sedang menunggu verifikasi.';
      case LapakStatus.rejected:
        return 'Verifikasi ditolak. Perbarui lalu ajukan ulang.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final photoCount = _photos.where((p) => p != null).length;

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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _needsReview
                          ? 'Lapak akan ditinjau sebelum tampil ke pelanggan.'
                          : 'Perubahan langsung tersimpan di lapakmu.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      label: _submitLabel,
                      isLoading: _saving,
                      onPressed: _onSubmit,
                    ),
                  ],
                ),
              ),
            ),
      body: Column(
        children: [
          ScreenHeader(
            showBack: true,
            title: _isEdit ? 'Edit Lapak' : 'Tambah Detail Lapak',
            subtitle: _isEdit
                ? 'Lalang · Perbarui detail usaha Anda'
                : 'Lalang · Lengkapi usaha baru Anda',
          ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kartu draf / status
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            color: AppColors.primary,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _draftTitle,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _draftSubtitle,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Informasi usaha
                    _sectionTitle('Informasi usaha'),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Nama Lapak',
                      hint: 'Contoh: Warung Sarapan Bu Sari',
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) =>
                          Validators.required(v, field: 'Nama lapak'),
                    ),
                    const SizedBox(height: 16),
                    if (_categoriesLoading)
                      const _CategoryLoading()
                    else if (_categoriesError != null)
                      _CategoryError(
                        message: _categoriesError!,
                        onRetry: () {
                          setState(() {
                            _categoriesLoading = true;
                            _categoriesError = null;
                          });
                          _loadCategories();
                        },
                      )
                    else
                      AppDropdownField(
                        key: ValueKey('kategori-${_categoryOptions.length}'),
                        label: 'Kategori Usaha',
                        hint: 'Pilih kategori usaha',
                        items: _allCategories,
                        initialValue: _category,
                        fillColor: Colors.white,
                        borderColor: AppColors.border,
                        onChanged: (v) => setState(() => _category = v),
                        validator: (v) =>
                            v == null ? 'Kategori usaha wajib dipilih' : null,
                      ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Deskripsi Singkat',
                      hint: 'Ceritakan usaha Anda dalam beberapa kalimat',
                      controller: _descController,
                      keyboardType: TextInputType.multiline,
                      minLines: 4,
                      maxLines: 6,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) => Validators.required(v, field: 'Deskripsi'),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Nomor WhatsApp Usaha',
                      hint: '0812 3456 7890',
                      controller: _waController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                      ],
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Rentang Harga',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Rp Min',
                            hint: '10.000',
                            controller: _minController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [ThousandsSeparatorFormatter()],
                            fillColor: Colors.white,
                            borderColor: AppColors.border,
                            validator: (v) =>
                                Validators.price(v, field: 'Harga min'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            label: 'Rp Max',
                            hint: '25.000',
                            controller: _maxController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [ThousandsSeparatorFormatter()],
                            fillColor: Colors.white,
                            borderColor: AppColors.border,
                            validator: (v) =>
                                Validators.maxPrice(v, _minController.text),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Jam operasional
                    Row(
                      key: _hoursKey,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sectionTitle('Jam Operasional'),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'WITA',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _helper('Atur hari aktif dan jam buka–tutup usaha Anda.'),
                    const SizedBox(height: 12),
                    OperatingHoursCard(
                      schedule: _schedule,
                      onToggle: (i, active) => setState(
                        () => _schedule[i] = _schedule[i].copyWith(active: active),
                      ),
                      onPickTime: _pickTime,
                    ),
                    const SizedBox(height: 28),

                    // Peta: ketuk untuk memilih titik
                    _sectionTitle('Penentuan Titik Peta'),
                    const SizedBox(height: 12),
                    LocationPreviewMap(point: _point, onTap: _pickLocation),
                    const SizedBox(height: 12),
                    const Text(
                      'Ketuk peta untuk menentukan titik pasti lokasi usaha Anda',
                      style: TextStyle(fontSize: 13, color: AppColors.navy),
                    ),
                    const SizedBox(height: 8),
                    // TODO: tampilkan alamat dari reverse geocoding titik ini
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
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
                    const SizedBox(height: 28),

                    // Galeri foto
                    Row(
                      key: _photoSectionKey,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sectionTitle('Unggah Galeri Foto'),
                        Text(
                          '$photoCount / $_maxPhotos foto',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _helper('Maksimal 5 foto. Foto otomatis dikecilkan agar ringan.'),
                    const SizedBox(height: 12),
                    PhotoUploadGrid(
                      photos: _photos,
                      onAdd: _onAddPhoto,
                      onRemove: _onRemovePhoto,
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

class _CategoryLoading extends StatelessWidget {
  const _CategoryLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text(
            'Memuat kategori...',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CategoryError extends StatelessWidget {
  const _CategoryError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Kategori gagal dimuat. $message',
              style: const TextStyle(fontSize: 13, color: AppColors.error),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
