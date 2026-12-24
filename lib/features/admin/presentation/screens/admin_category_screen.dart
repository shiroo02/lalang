import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../customer/models/business_category.dart';
import '../../../customer/presentation/widgets/category_icon.dart';
import '../../data/admin_models.dart';
import '../../data/admin_repository.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Kategori usaha: aktifkan/nonaktifkan, edit, dan hapus.
class AdminCategoryScreen extends StatelessWidget {
  const AdminCategoryScreen({super.key});

  void _edit(BuildContext context, CategoryItem? c) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CategoryEditorScreen(category: c)),
    );
  }

  Future<void> _toggle(BuildContext context, CategoryItem c) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await AdminStore.instance.toggleCategory(c);
    if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _delete(BuildContext context, CategoryItem c) =>
      confirmDeleteRow(
        context,
        table: AdminRepository.categoryTable,
        id: c.id,
        title: 'Hapus Kategori Ini?',
        message:
            'Kategori "${c.name}" akan dihapus dari pilihan pencarian dan '
            'filter Scan Area. Kategori yang masih dipakai lapak tidak bisa '
            'dihapus; nonaktifkan saja.',
        done: 'Kategori ${c.name} dihapus',
      );

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => AdminPage(
        title: 'Kategori usaha',
        subtitle: 'Untuk pencarian dan Scan Area',
        showBack: true,
        cardPadding: const EdgeInsets.all(16),
        card: Column(
          children: [
            PrimaryButton(
              label: 'Tambah kategori baru',
              leadingIcon: Icons.add,
              onPressed: () => _edit(context, null),
            ),
            const SizedBox(height: 12),
            AdminNote('${store.activeCategoryCount} kategori aktif'),
          ],
        ),
        children: [
          if (store.categories.isEmpty)
            const EmptyState(
              icon: Icons.category_outlined,
              title: 'Belum ada kategori.',
            ),
          for (final c in store.categories)
            AdminListCard(
              onTap: () => _edit(context, c),
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              child: LayoutBuilder(
                builder: (context, box) => Row(
                  children: [
                    _CategoryAvatar(c),
                    const SizedBox(width: 12),
                    Expanded(child: _label(c)),
                    const SizedBox(width: 8),
                    Semantics(
                      label: 'Kategori ${c.name} aktif',
                      child: AppSwitch(
                        value: c.active,
                        onChanged: (_) => _toggle(context, c),
                      ),
                    ),
                    if (box.maxWidth >= 420) ...[
                      const SizedBox(width: 8),
                      CircleIconButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit',
                        flat: true,
                        onPressed: () => _edit(context, c),
                      ),
                      CircleIconButton(
                        icon: Icons.delete_outline,
                        tooltip: 'Hapus',
                        color: AppColors.error,
                        flat: true,
                        onPressed: () => _delete(context, c),
                      ),
                    ] else
                      PopupMenuButton<VoidCallback>(
                        tooltip: 'Menu ${c.name}',
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_vert,
                          color: AppColors.textSecondary,
                        ),
                        onSelected: (action) => action(),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: () => _edit(context, c),
                            child: const Text('Edit'),
                          ),
                          PopupMenuItem(
                            value: () => _delete(context, c),
                            child: const Text('Hapus'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _label(CategoryItem c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        c.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: AppText.body,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AdminNote(c.group),
          c.active
              ? const ToneChip('Aktif', AdminTone.success)
              : const ToneChip('Nonaktif', AdminTone.neutral),
        ],
      ),
    ],
  );
}

class _CategoryAvatar extends StatelessWidget {
  const _CategoryAvatar(this.category);

  final CategoryItem category;

  @override
  Widget build(BuildContext context) {
    final c = category;
    return CircleAvatar(
      radius: 20,
      backgroundColor: AppColors.primaryLight,
      child: CategoryIcon(
        BusinessCategory.fromDb(
          id: c.id,
          name: c.name,
          group: c.group.toLowerCase(),
          iconUrl: StorageUrls.categoryIcon(c.iconPath),
        ),
        size: 22,
        color: AppColors.primary,
      ),
    );
  }
}

/// Menambah ([category] null) atau mengedit satu kategori dan ikonnya.
class CategoryEditorScreen extends StatefulWidget {
  const CategoryEditorScreen({super.key, this.category});

  final CategoryItem? category;

  @override
  State<CategoryEditorScreen> createState() => _CategoryEditorScreenState();
}

class _CategoryEditorScreenState extends State<CategoryEditorScreen> {
  late final _name = TextEditingController(text: widget.category?.name);
  late String _group = widget.category?.group ?? 'UMKM';

  AdminStore get _store => AdminStore.instance;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    final c = widget.category;
    final error = c == null
        ? await _store.addCategory(_name.text, _group)
        : await _store.editCategory(c.id, _name.text, _group);
    if (!mounted) return;
    if (error != null) return _snack(error);
    if (c == null) _snack('Kategori ditambahkan ke kelompok $_group');
    Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        // Dari store: ikon baru langsung tampil setelah diunggah.
        final c =
            _store.categories
                .where((c) => c.id == widget.category?.id)
                .firstOrNull ??
            widget.category;

        return AdminPage(
          title: c == null ? 'Tambah kategori baru' : 'Edit kategori',
          showBack: true,
          card: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'Nama kategori',
                hint: 'Nama kategori',
                controller: _name,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),
              AppDropdownField(
                label: 'Kelompok',
                items: AdminStore.categoryGroups,
                initialValue: _group,
                onChanged: (v) => setState(() => _group = v ?? _group),
                borderColor: AppColors.border,
              ),
              const SizedBox(height: 16),
              if (c == null)
                const AdminNote('Ikon bisa diganti setelah kategori disimpan.')
              else
                AdminListCard(
                  onTap: () => _changeIcon(c),
                  child: Row(
                    children: [
                      _CategoryAvatar(c),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ganti ikon',
                              style: TextStyle(
                                fontSize: AppText.button,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            AdminNote(
                              'PNG, JPG, atau WebP (diperkecil otomatis).',
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.upload_outlined,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Simpan',
                trailingIcon: Icons.check,
                onPressed: _save,
              ),
            ],
          ),
        );
      },
    );
  }
}
