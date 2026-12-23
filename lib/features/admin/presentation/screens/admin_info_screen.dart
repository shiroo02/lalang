import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../customer/models/business_category.dart';
import '../../../customer/presentation/widgets/category_icon.dart';
import '../../../mitra/data/lapak_store.dart';
import '../../data/admin_models.dart';
import '../../data/admin_repository.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Informasi Aplikasi ("Lainnya"): kelola panduan/pengumuman (draf & terbit),
/// kategori usaha, dan lihat aturan layanan.
class AdminInfoScreen extends StatefulWidget {
  const AdminInfoScreen({super.key});

  @override
  State<AdminInfoScreen> createState() => _AdminInfoScreenState();
}

class _AdminInfoScreenState extends State<AdminInfoScreen> {
  static const List<String> _filterNames = ['Semua', 'Draf', 'Terbit'];

  final _title = TextEditingController();
  final _body = TextEditingController();
  final _newCategory = TextEditingController();
  final _formKey = GlobalKey();

  String? _selectedId;
  bool _isNew = false;
  String _type = AdminStore.infoTypes.first;
  String _audience = AdminStore.audiences.first;
  String? _titleError;
  String? _bodyError;

  int _filter = 0; // 0 semua, 1 draf, 2 terbit
  bool _listExpanded = false;
  bool _showAllCategories = false;
  String _newGroup = 'UMKM';

  AdminStore get _store => AdminStore.instance;

  @override
  void initState() {
    super.initState();
    final first = _store.infos.firstOrNull;
    if (first != null) _load(first);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _newCategory.dispose();
    super.dispose();
  }

  void _load(InfoItem item) {
    _selectedId = item.id;
    _isNew = false;
    _title.text = item.title;
    _body.text = item.body;
    _type = item.type;
    _audience = item.audience;
    _titleError = null;
    _bodyError = null;
  }

  void _startNew() {
    setState(() {
      _selectedId = null;
      _isNew = true;
      _title.clear();
      _body.clear();
      _type = AdminStore.infoTypes.first;
      _audience = AdminStore.audiences.first;
      _titleError = null;
      _bodyError = null;
    });
  }

  void _cancelNew() {
    final first = _store.infos.firstOrNull;
    setState(() {
      if (first != null) {
        _load(first);
      } else {
        _isNew = false;
      }
    });
  }

  /// Menggulir ke form edit agar isi yang dipilih langsung terlihat.
  void _scrollToForm() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _formKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          alignment: 0.02,
        );
      }
    });
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save({required bool publish}) async {
    final title = _title.text.trim();
    final body = _body.text.trim();

    setState(() {
      _titleError = title.length < 3 || title.length > 120
          ? 'Judul 3–120 huruf'
          : null;
      _bodyError = (publish && body.isEmpty)
          ? 'Isi informasi wajib diisi untuk diterbitkan'
          : null;
    });
    if (_titleError != null || _bodyError != null) return;

    if (publish) {
      final ok = await showConfirmDialog(
        context,
        icon: Icons.campaign_outlined,
        title: 'Terbitkan Informasi?',
        message: 'Informasi ini akan tampil di aplikasi untuk '
            '${_audience == 'Semua' ? 'semua pengguna' : _audience.toLowerCase()}.',
        confirmLabel: 'Ya, Terbitkan',
      );
      if (!ok || !mounted) return;
    }

    final (error, id) = await _store.saveInfo(InfoItem(
      id: _selectedId ?? '',
      title: title,
      type: _type,
      audience: _audience,
      body: body,
      published: publish,
    ));
    if (!mounted) return;
    if (error != null) return _snack(error);
    setState(() {
      _selectedId = id;
      _isNew = false;
    });
    _snack(publish ? 'Informasi diterbitkan' : 'Disimpan sebagai draf');
  }

  Future<void> _addCategory() async {
    final error = await _store.addCategory(_newCategory.text, _newGroup);
    if (!mounted) return;
    if (error != null) return _snack(error);
    _newCategory.clear();
    FocusScope.of(context).unfocus();
    _snack('Kategori ditambahkan ke kelompok $_newGroup');
  }

  Future<void> _editCategory(CategoryItem c) async {
    final nameCtrl = TextEditingController(text: c.name);
    var group = c.group;

    final saved = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Edit kategori',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                label: 'Nama kategori',
                hint: 'Nama kategori',
                controller: nameCtrl,
              ),
              const SizedBox(height: 14),
              AppDropdownField(
                label: 'Kelompok',
                items: AdminStore.categoryGroups,
                initialValue: group,
                onChanged: (v) => setLocal(() => group = v ?? group),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'Simpan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );

    final name = nameCtrl.text;
    nameCtrl.dispose();
    if (saved != true || !mounted) return;

    final error = await _store.editCategory(c.id, name, group);
    if (mounted && error != null) _snack(error);
  }

  Future<void> _toggleCategory(CategoryItem c) async {
    final error = await _store.toggleCategory(c);
    if (mounted && error != null) _snack(error);
  }

  Future<void> _changeIcon(CategoryItem c) async {
    String? error;
    try {
      final png = await pickIcon();
      if (png == null) return;
      error = await _store.setCategoryIcon(c, png);
    } catch (_) {
      error = 'Gambar tidak bisa dibaca. Gunakan PNG, JPG, atau WebP.';
    }
    if (mounted) _snack(error ?? 'Ikon ${c.name} diperbarui');
  }

  /// Snackbar "dihapus" dengan tombol Urungkan.
  void _snackDeleted(String text, String table, Map<String, dynamic> row) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () async {
              final error = await _store.restoreRow(table, row);
              if (mounted && error != null) _snack(error);
            },
          ),
        ),
      );
  }

  Future<void> _deleteInfo(InfoItem item) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.delete_outline,
      title: 'Hapus Informasi Ini?',
      message: item.published
          ? '"${item.title}" sudah terbit dan akan hilang dari aplikasi '
              'pengguna.'
          : '"${item.title}" akan dihapus dari daftar draf.',
      confirmLabel: 'Ya, Hapus',
    );
    if (!ok || !mounted) return;

    final (error, row) =
        await _store.deleteRow(AdminRepository.infoTable, item.id);
    if (!mounted) return;
    if (row == null) return _snack(error ?? 'Gagal menghapus. Coba lagi.');

    setState(() {
      if (_selectedId == item.id) {
        final next = _store.infos.firstOrNull;
        if (next != null) {
          _load(next);
        } else {
          _selectedId = null;
          _isNew = true;
          _title.clear();
          _body.clear();
        }
      }
    });

    _snackDeleted(
        'Informasi ${item.title} dihapus', AdminRepository.infoTable, row);
  }

  Future<void> _deleteCategory(CategoryItem c) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.delete_outline,
      title: 'Hapus Kategori Ini?',
      message: 'Kategori "${c.name}" akan dihapus dari pilihan pencarian dan '
          'filter Scan Area. Kategori yang masih dipakai lapak tidak bisa '
          'dihapus; nonaktifkan saja.',
      confirmLabel: 'Ya, Hapus',
    );
    if (!ok || !mounted) return;

    final (error, row) =
        await _store.deleteRow(AdminRepository.categoryTable, c.id);
    if (!mounted) return;
    if (row == null) return _snack(error ?? 'Gagal menghapus. Coba lagi.');

    _snackDeleted(
        'Kategori ${c.name} dihapus', AdminRepository.categoryTable, row);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final infos = _store.infos;
        final filtered = [
          for (final i in infos)
            if (_filter == 0 ||
                (_filter == 1 && !i.published) ||
                (_filter == 2 && i.published))
              i,
        ];
        final collapsed =
            !_listExpanded && filtered.length > kAdminCollapsedCount;
        final shown =
            collapsed ? filtered.take(kAdminCollapsedCount).toList() : filtered;

        final current = infos.where((i) => i.id == _selectedId).firstOrNull;
        final published = current?.published ?? false;

        final categories = _store.categories;
        final shownCategories = _showAllCategories
            ? categories
            : categories.take(kAdminCollapsedCount).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const AdminPageHeader(
              title: 'Informasi Aplikasi',
              subtitle:
                  'Kelola kategori, panduan, dan pengumuman untuk pengguna.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_store.draftCount} draf',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    '${_store.publishedCount} terbit',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                  Text(
                    '${_store.activeCategoryCount} kategori aktif',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- Daftar informasi (filter + ringkas) ----
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Daftar informasi',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${shown.length} dari ${filtered.length} informasi'
                              '${_filter == 0 ? '' : ' (${_filterNames[_filter].toLowerCase()})'}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<int>(
                        tooltip: 'Filter informasi',
                        initialValue: _filter,
                        onSelected: (v) => setState(() {
                          _filter = v;
                          _listExpanded = false;
                        }),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 0,
                            child: Text('Semua (${infos.length})'),
                          ),
                          PopupMenuItem(
                            value: 1,
                            child: Text('Draf (${_store.draftCount})'),
                          ),
                          PopupMenuItem(
                            value: 2,
                            child: Text('Terbit (${_store.publishedCount})'),
                          ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.filter_list,
                                  size: 18, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Text(
                                _filterNames[_filter],
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const Icon(Icons.expand_more,
                                  size: 18, color: AppColors.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Tidak ada informasi dengan filter ini.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final item in shown)
                      SelectableTile(
                        selected: item.id == _selectedId,
                        onTap: () {
                          setState(() => _load(item));
                          _scrollToForm();
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: item.id == _selectedId
                                    ? AppColors.primary
                                    : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.type} · ${item.audience}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                Text(
                                  item.statusLabel,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: item.published
                                        ? AppColors.success
                                        : AppColors.warning,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                TextLink(
                                  label: 'Hapus',
                                  color: AppColors.error,
                                  fontSize: 12.5,
                                  padding: 4,
                                  onTap: () => _deleteInfo(item),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  if (filtered.length > kAdminCollapsedCount)
                    ShowAllButton(
                      expanded: _listExpanded,
                      total: filtered.length,
                      onTap: () =>
                          setState(() => _listExpanded = !_listExpanded),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- Edit / buat informasi ----
            KeyedSubtree(
              key: _formKey,
              child: AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isNew ? 'Informasi baru' : 'Edit informasi',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        Text(
                          published ? 'Terbit' : 'Draf',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: published
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (_isNew)
                      TextLink(label: 'Batal', onTap: _cancelNew, padding: 0)
                    else
                      TextLink(
                        label: '+ Buat informasi baru',
                        onTap: _startNew,
                        padding: 0,
                      ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Judul',
                      hint: 'Judul informasi',
                      controller: _title,
                    ),
                    if (_titleError != null) _FieldError(_titleError!),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppDropdownField(
                            key: ValueKey('type-${_selectedId ?? 'new'}'),
                            label: 'Jenis konten',
                            items: AdminStore.infoTypes,
                            initialValue: _type,
                            onChanged: (v) =>
                                setState(() => _type = v ?? _type),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppDropdownField(
                            key: ValueKey('aud-${_selectedId ?? 'new'}'),
                            label: 'Ditujukan untuk',
                            items: AdminStore.audiences,
                            initialValue: _audience,
                            onChanged: (v) =>
                                setState(() => _audience = v ?? _audience),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Isi informasi',
                      hint: 'Tulis isi informasi...',
                      controller: _body,
                      keyboardType: TextInputType.multiline,
                      minLines: 5,
                      maxLines: 9,
                    ),
                    if (_bodyError != null) _FieldError(_bodyError!),
                    const SizedBox(height: 10),
                    Text(
                      published
                          ? 'Informasi ini berstatus terbit. "Simpan draf" akan '
                              'menariknya kembali menjadi draf.'
                          : 'Draf belum tampil di aplikasi. Periksa kembali '
                              'sebelum diterbitkan.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryOutlineButton(
                            label: 'Simpan draf',
                            onPressed: () => _save(publish: false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: () => _save(publish: true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const Text('Terbitkan'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ---- Kategori usaha ----
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminSectionHeader(
                    title: 'Kategori usaha',
                    action: _showAllCategories
                        ? 'Ringkas ›'
                        : 'Lihat ${categories.length} kategori ›',
                    onAction: () =>
                        setState(() => _showAllCategories = !_showAllCategories),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kategori dipakai pada pencarian dan filter Scan Area. '
                    'Ikon: PNG, JPG, atau WebP (diperkecil otomatis).',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final c in shownCategories)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.fieldFill,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CategoryIcon(
                                BusinessCategory.fromDb(
                                  id: c.id,
                                  name: c.name,
                                  group: c.group.toLowerCase(),
                                  iconUrl:
                                      StorageUrls.categoryIcon(c.iconPath),
                                ),
                                size: 28,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: c.active
                                            ? AppColors.navy
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      c.group,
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
                          Wrap(
                            alignment: WrapAlignment.end,
                            children: [
                              TextLink(
                                label: c.active ? 'Aktif' : 'Nonaktif',
                                color: c.active
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                fontSize: 13,
                                padding: 8,
                                onTap: () => _toggleCategory(c),
                              ),
                              TextLink(
                                label: 'Ganti ikon',
                                fontSize: 13,
                                padding: 8,
                                onTap: () => _changeIcon(c),
                              ),
                              TextLink(
                                label: 'Edit',
                                fontSize: 13,
                                padding: 8,
                                onTap: () => _editCategory(c),
                              ),
                              TextLink(
                                label: 'Hapus',
                                color: AppColors.error,
                                fontSize: 13,
                                padding: 8,
                                onTap: () => _deleteCategory(c),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tambah kategori baru',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    hint: 'Nama kategori baru...',
                    controller: _newCategory,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _addCategory(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: AppDropdownField(
                          label: 'Kelompok',
                          items: AdminStore.categoryGroups,
                          initialValue: _newGroup,
                          onChanged: (v) =>
                              setState(() => _newGroup = v ?? _newGroup),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _addCategory,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('+ Tambah'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminInfoBox(
              title: 'Aturan layanan Lalang',
              body: 'Maksimal ${LapakRules.maxPerAccount} lapak per akun · '
                  '1 lapak buka bersamaan · Radius scan 100 m–10 km (tamu 1 km).',
            ),
          ],
        );
      },
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.error,
        ),
      ),
    );
  }
}
