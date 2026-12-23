import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../mitra/data/lapak_store.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_repository.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Informasi Aplikasi: daftar panduan, pengumuman, dan lainnya (draf & terbit).
class AdminInfoScreen extends StatefulWidget {
  const AdminInfoScreen({super.key});

  @override
  State<AdminInfoScreen> createState() => _AdminInfoScreenState();
}

class _AdminInfoScreenState extends State<AdminInfoScreen> {
  int _filter = 0; // 0 semua, 1 draf, 2 terbit
  bool _expanded = false;

  AdminStore get _store => AdminStore.instance;

  void _edit(InfoItem? item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InfoEditorScreen(item: item)),
    );
  }

  Future<void> _delete(InfoItem item) => confirmDeleteRow(
    context,
    table: AdminRepository.infoTable,
    id: item.id,
    title: 'Hapus Informasi Ini?',
    message: item.published
        ? '"${item.title}" sudah terbit dan akan hilang dari aplikasi '
              'pengguna.'
        : '"${item.title}" akan dihapus dari daftar draf.',
    done: 'Informasi ${item.title} dihapus',
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final filtered = [
          for (final i in _store.infos)
            if (_filter == 0 || i.published == (_filter == 2)) i,
        ];
        final long = filtered.length > kAdminCollapsedCount;
        final shown = long && !_expanded
            ? filtered.take(kAdminCollapsedCount).toList()
            : filtered;

        return AdminPage(
          title: 'Informasi Aplikasi',
          subtitle: 'Kelola panduan dan pengumuman untuk pengguna.',
          showBack: true,
          cardPadding: const EdgeInsets.all(16),
          card: Column(
            children: [
              PrimaryButton(
                label: 'Buat informasi baru',
                leadingIcon: Icons.add,
                onPressed: () => _edit(null),
              ),
              const SizedBox(height: 12),
              SegmentTabs(
                labels: [
                  'Semua (${_store.infos.length})',
                  'Draf (${_store.draftCount})',
                  'Terbit (${_store.publishedCount})',
                ],
                selected: _filter,
                onChanged: (i) => setState(() {
                  _filter = i;
                  _expanded = false;
                }),
              ),
            ],
          ),
          children: [
            if (filtered.isEmpty)
              const EmptyState(
                icon: Icons.article_outlined,
                title: 'Tidak ada informasi dengan filter ini.',
              ),
            for (final item in shown)
              AdminListCard(
                onTap: () => _edit(item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AdminTitleRow(
                      title: item.title,
                      subtitle: '${item.type} · ${item.audience}',
                      chip: _statusChip(item.published),
                    ),
                    const Divider(height: 25, color: AppColors.border),
                    Row(
                      children: [
                        Expanded(
                          child: AdminNote(
                            item.publishedAt == null
                                ? ''
                                : 'Terbit ${AdminFormat.long(item.publishedAt!)}',
                          ),
                        ),
                        CircleIconButton(
                          icon: Icons.edit_outlined,
                          tooltip: 'Edit',
                          flat: true,
                          onPressed: () => _edit(item),
                        ),
                        CircleIconButton(
                          icon: Icons.delete_outline,
                          tooltip: 'Hapus',
                          color: AppColors.error,
                          flat: true,
                          onPressed: () => _delete(item),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            if (long)
              ShowAllButton(
                expanded: _expanded,
                total: filtered.length,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            AdminInfoBox(
              title: 'Aturan layanan Lalang',
              body:
                  'Maksimal ${LapakRules.maxPerAccount} lapak per akun · '
                  '1 lapak buka bersamaan · Radius scan 100 m–10 km (tamu 1 km).',
            ),
          ],
        );
      },
    );
  }
}

Widget _statusChip(bool published) => published
    ? const ToneChip('Terbit', AdminTone.success)
    : const ToneChip('Draf', AdminTone.warning);

/// Membuat ([item] null) atau mengedit satu informasi.
class InfoEditorScreen extends StatefulWidget {
  const InfoEditorScreen({super.key, this.item});

  final InfoItem? item;

  @override
  State<InfoEditorScreen> createState() => _InfoEditorScreenState();
}

class _InfoEditorScreenState extends State<InfoEditorScreen> {
  late final _title = TextEditingController(text: widget.item?.title);
  late final _body = TextEditingController(text: widget.item?.body);
  late String _type = widget.item?.type ?? AdminStore.infoTypes.first;
  late String _audience = widget.item?.audience ?? AdminStore.audiences.first;
  String? _titleError;
  String? _bodyError;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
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
        message:
            'Informasi ini akan tampil di aplikasi untuk '
            '${_audience == 'Semua' ? 'semua pengguna' : _audience.toLowerCase()}.',
        confirmLabel: 'Ya, Terbitkan',
      );
      if (!ok || !mounted) return;
    }

    final (error, _) = await AdminStore.instance.saveInfo(
      InfoItem(
        id: widget.item?.id ?? '',
        title: title,
        type: _type,
        audience: _audience,
        body: body,
        published: publish,
      ),
    );
    if (!mounted) return;
    if (error != null) return _snack(error);
    _snack(publish ? 'Informasi diterbitkan' : 'Disimpan sebagai draf');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final published = widget.item?.published ?? false;

    return AdminPage(
      title: widget.item == null ? 'Informasi baru' : 'Edit informasi',
      subtitle: 'Buat informasi atau perbarui konten yang sudah ada.',
      showBack: true,
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(child: AdminNote('Status saat ini')),
              _statusChip(published),
            ],
          ),
          const Divider(height: 25, color: AppColors.border),
          AppTextField(
            label: 'Judul',
            hint: 'Judul informasi',
            controller: _title,
          ),
          if (_titleError != null) AdminFieldError(_titleError!),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppDropdownField(
                  label: 'Jenis konten',
                  items: AdminStore.infoTypes,
                  initialValue: _type,
                  onChanged: (v) => setState(() => _type = v ?? _type),
                  borderColor: AppColors.border,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppDropdownField(
                  label: 'Ditujukan untuk',
                  items: AdminStore.audiences,
                  initialValue: _audience,
                  onChanged: (v) => setState(() => _audience = v ?? _audience),
                  borderColor: AppColors.border,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Isi informasi',
            hint: 'Tulis isi informasi...',
            controller: _body,
            keyboardType: TextInputType.multiline,
            minLines: 6,
            maxLines: 12,
          ),
          if (_bodyError != null) AdminFieldError(_bodyError!),
          const SizedBox(height: 10),
          AdminNote(
            published
                ? 'Informasi ini berstatus terbit. "Simpan draf" akan '
                      'menariknya kembali menjadi draf.'
                : 'Draf belum tampil di aplikasi. Periksa kembali sebelum '
                      'diterbitkan.',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Simpan draf',
                  onPressed: () => _save(publish: false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Terbitkan',
                  onPressed: () => _save(publish: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
