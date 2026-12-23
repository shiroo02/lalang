import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Pengguna & Mitra: cari, filter, lihat detail, batasi / pulihkan akses,
/// atau hapus akun secara permanen.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const List<String> _statuses = ['Semua status', 'Aktif', 'Dibatasi'];

  final _search = TextEditingController();
  final _reason = TextEditingController();
  int _kind = 0; // 0 semua, 1 pelanggan, 2 mitra
  String _status = _statuses.first;
  String? _selectedId;
  bool _reasonError = false;
  bool _expanded = false;

  AdminStore get _store => AdminStore.instance;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _select(String id) {
    setState(() {
      _selectedId = id;
      _reason.clear();
      _reasonError = false;
    });
  }

  Future<void> _restrict(AdminUser u) async {
    if (_reason.text.trim().isEmpty) {
      setState(() => _reasonError = true);
      _snack('Tulis alasan pembatasan terlebih dahulu');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      icon: Icons.lock_outline,
      title: 'Batasi Akun Ini?',
      message: '${u.name} tidak akan bisa memakai fitur akun sampai akses '
          'dipulihkan. Akun tidak dihapus.',
      confirmLabel: 'Ya, Batasi',
    );
    if (!ok || !mounted) return;

    final error = await _store.setRestricted(u.id,
        restricted: true, reason: _reason.text);
    if (!mounted) return;
    if (error != null) return _snack(error);
    _reason.clear();
    setState(() => _reasonError = false);
    _snack('Akun ${u.name} dibatasi');
  }

  /// Konfirmasi berlapis: ketik HAPUS agar tidak terhapus karena salah tekan.
  Future<bool> _confirmByTyping(AdminUser u) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Hapus Akun Permanen?',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.error),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Akun ${u.name} beserta lapak dan datanya akan dihapus '
                'permanen. Tindakan ini TIDAK bisa dibatalkan.',
                style: const TextStyle(height: 1.5),
              ),
              const SizedBox(height: 14),
              const Text('Ketik HAPUS untuk melanjutkan:'),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setLocal(() {}),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'HAPUS',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: ctrl.text.trim().toUpperCase() == 'HAPUS'
                  ? () => Navigator.pop(ctx, true)
                  : null,
              child: const Text(
                'Hapus Permanen',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    return ok == true;
  }

  Future<void> _deleteAccount(AdminUser u) async {
    if (_reason.text.trim().length < 5) {
      setState(() => _reasonError = true);
      _snack('Tulis alasan penghapusan (minimal 5 huruf)');
      return;
    }
    if (!await _confirmByTyping(u) || !mounted) return;

    final error = await _store.deleteUser(u.id, _reason.text);
    if (!mounted) return;
    if (error != null) return _snack(error);
    _reason.clear();
    setState(() {
      _reasonError = false;
      _selectedId = null;
    });
    _snack('Akun ${u.name} dihapus permanen');
    await _deletePhotos(u);
  }

  /// Akunnya sudah terhapus; bila fotonya gagal dihapus, tawarkan coba lagi.
  Future<void> _deletePhotos(AdminUser u) async {
    while (true) {
      final error = await _store.deleteUserPhotos(u.id);
      if (error == null || !mounted) return;
      final retry = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Foto belum terhapus'),
          content: SelectableText(
            'Akun ${u.name} sudah dihapus, tetapi sebagian fotonya masih '
            'tersimpan di server.\n\n$error\n\n'
            'Jika ditutup, hapus folder ini lewat Storage di Supabase '
            '(lapak-photos dan news-photos):\n${u.id}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tutup'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
      if (retry != true || !mounted) return;
    }
  }

  Future<void> _restore(AdminUser u) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.lock_open,
      title: 'Pulihkan Akses?',
      message: '${u.name} akan bisa memakai akunnya kembali.',
      confirmLabel: 'Ya, Pulihkan',
    );
    if (!ok || !mounted) return;

    final error = await _store.setRestricted(u.id, restricted: false);
    if (!mounted) return;
    if (error != null) return _snack(error);
    _snack('Akses ${u.name} dipulihkan');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final query = _search.text.trim().toLowerCase();
        final users = [
          for (final u in _store.users)
            if ((_kind == 0 ||
                    (_kind == 1 && u.kind == AccountKind.customer) ||
                    (_kind == 2 && u.kind == AccountKind.mitra)) &&
                (_status == _statuses[0] ||
                    (_status == _statuses[1] && !u.restricted) ||
                    (_status == _statuses[2] && u.restricted)) &&
                (query.isEmpty ||
                    u.name.toLowerCase().contains(query) ||
                    u.email.toLowerCase().contains(query)))
              u,
        ];
        final selected =
            users.where((u) => u.id == _selectedId).firstOrNull ??
                users.firstOrNull;

        const collapsedCount = 4;
        final collapsed =
            !_expanded && query.isEmpty && users.length > collapsedCount;
        final shown = collapsed ? users.take(collapsedCount).toList() : users;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const AdminPageHeader(
              title: 'Pengguna & Mitra',
              subtitle:
                  'Kelola akses pelanggan dan penyedia usaha secara terukur.',
            ),
            const SizedBox(height: 16),
            SegmentTabs(
              labels: [
                'Semua (${AdminFormat.number(_store.totalUsers)})',
                'Pelanggan (${AdminFormat.number(_store.totalCustomers)})',
                'Mitra (${AdminFormat.number(_store.totalMitra)})',
              ],
              selected: _kind,
              onChanged: (i) => setState(() => _kind = i),
            ),
            const SizedBox(height: 12),
            AppTextField(
              hint: 'Cari nama atau email pengguna...',
              controller: _search,
              keyboardType: TextInputType.emailAddress,
              fillColor: Colors.white,
              borderColor: AppColors.border,
            ),
            const SizedBox(height: 12),
            AppDropdownField(
              items: _statuses,
              initialValue: _status,
              onChanged: (v) => setState(() => _status = v ?? _statuses.first),
              fillColor: Colors.white,
              borderColor: AppColors.border,
            ),
            const SizedBox(height: 14),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminSectionHeader(
                    title: 'Pengguna terdaftar',
                    subtitle:
                        '${AdminFormat.number(_store.activeCount)} aktif · ${_store.restrictedCount} dibatasi',
                  ),
                  const SizedBox(height: 14),
                  if (users.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Tidak ada akun yang cocok.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final u in shown)
                      SelectableTile(
                        selected: u.id == selected?.id,
                        onTap: () => _select(u.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: u.id == selected?.id
                                    ? AppColors.primary
                                    : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              u.email,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    u.kind == AccountKind.mitra
                                        ? 'Mitra · ${_store.lapaksOf(u).length} lapak'
                                        : 'Pelanggan',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                                Text(
                                  u.restricted ? 'Dibatasi' : 'Aktif',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: u.restricted
                                        ? AppColors.error
                                        : AppColors.success,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  u.id == selected?.id ? 'Dipilih' : 'Detail ›',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  if (query.isEmpty && users.length > collapsedCount) ...[
                    ShowAllButton(
                      expanded: _expanded,
                      total: users.length,
                      onTap: () => setState(() => _expanded = !_expanded),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Menampilkan ${shown.length} dari ${AdminFormat.number(_store.totalUsers)} akun.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 16),
              _AccountDetail(
                user: selected,
                lapaks: _store.lapaksOf(selected),
                reason: _reason,
                reasonError: _reasonError,
                onRestrict: () => _restrict(selected),
                onRestore: () => _restore(selected),
                onDelete: () => _deleteAccount(selected),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _AccountDetail extends StatelessWidget {
  const _AccountDetail({
    required this.user,
    required this.lapaks,
    required this.reason,
    required this.reasonError,
    required this.onRestrict,
    required this.onRestore,
    required this.onDelete,
  });

  final AdminUser user;
  final List<LapakSubmission> lapaks;
  final TextEditingController reason;
  final bool reasonError;
  final VoidCallback onRestrict;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  String _lapakStatus(LapakSubmission s) {
    final status = switch (s.status) {
      SubmissionStatus.approved => 'Disetujui',
      SubmissionStatus.pending => 'Menunggu',
      SubmissionStatus.rejected => 'Ditolak',
    };
    return '$status · ${s.isOpen ? 'Buka' : 'Tutup'}';
  }

  @override
  Widget build(BuildContext context) {
    final u = user;

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail akun',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            u.name,
            style: const TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            u.email,
            style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            '${u.kindLabel} · ${u.restricted ? 'Akun dibatasi' : 'Akun aktif'}',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: u.restricted ? AppColors.error : AppColors.success,
            ),
          ),
          if (u.restricted && (u.restrictionReason ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            AdminInfoBox(
              title: 'Alasan pembatasan',
              body: u.restrictionReason!,
              tone: AdminTone.warning,
            ),
          ],
          if (u.kind == AccountKind.mitra) ...[
            const SizedBox(height: 16),
            const Text(
              'Lapak milik akun',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 10),
            if (lapaks.isEmpty)
              const Text(
                'Belum ada lapak.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              for (final s in lapaks)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _lapakStatus(s),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3F0),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFAD4CC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tindakan akun',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  u.restricted
                      ? 'Pulihkan akses jika pembatasan sudah tidak diperlukan.'
                      : 'Pembatasan bersifat sementara dan bisa dipulihkan. '
                          'Alasan wajib diisi.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  hint: 'Tulis alasan tindakan...',
                  controller: reason,
                  keyboardType: TextInputType.multiline,
                  minLines: 2,
                  maxLines: 4,
                  fillColor: Colors.white,
                  borderColor: AppColors.border,
                ),
                const NotePrivacyHint(),
                if (reasonError) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Alasan wajib diisi (minimal 5 huruf).',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (!u.restricted)
                  DangerOutlineButton(
                    label: 'Tinjau Pembatasan',
                    onPressed: onRestrict,
                  )
                else
                  PrimaryOutlineButton(
                    label: 'Pulihkan Akses',
                    onPressed: onRestore,
                  ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFFAD4CC)),
                const SizedBox(height: 14),
                const Text(
                  'Hapus akun permanen',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Menghapus akun beserta lapak dan datanya. Tidak bisa '
                  'dibatalkan — jika hanya ingin menghentikan akses, gunakan '
                  'pembatasan.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                DangerButton(
                  label: 'Hapus Akun Permanen',
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
