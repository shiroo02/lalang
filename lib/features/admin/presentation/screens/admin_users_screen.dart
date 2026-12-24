import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/button_pair.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../mitra/presentation/widgets/section_card.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Pengguna & Mitra: cari dan saring akun.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const List<String> _statuses = ['Semua status', 'Aktif', 'Dibatasi'];

  final _search = TextEditingController();
  int _kind = 0; // 0 semua, 1 pelanggan, 2 mitra
  String _status = _statuses.first;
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
    super.dispose();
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
        final long = query.isEmpty && users.length > kAdminCollapsedCount;
        final shown = long && !_expanded
            ? users.take(kAdminCollapsedCount).toList()
            : users;

        return AdminPage(
          title: 'Pengguna & Mitra',
          subtitle: 'Kelola akses pelanggan dan penyedia usaha secara terukur.',
          cardPadding: const EdgeInsets.all(16),
          card: Column(
            children: [
              AppTextField(
                hint: 'Cari nama atau email...',
                prefixIcon: Icons.search,
                controller: _search,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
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
              AppDropdownField(
                items: _statuses,
                initialValue: _status,
                onChanged: (v) =>
                    setState(() => _status = v ?? _statuses.first),
                borderColor: AppColors.border,
              ),
            ],
          ),
          children: [
            AdminListTitle(
              title: 'Pengguna terdaftar',
              subtitle:
                  '${AdminFormat.number(_store.activeCount)} aktif · '
                  '${_store.restrictedCount} dibatasi',
            ),
            if (users.isEmpty)
              const EmptyState(
                icon: Icons.person_search_outlined,
                title: 'Tidak ada akun yang cocok.',
              ),
            for (final u in shown)
              AdminListCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => UserDetailScreen(user: u)),
                ),
                child: Row(
                  children: [
                    InitialsAvatar(name: u.name, size: 48),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _UserInfo(
                        user: u,
                        kind: u.kind == AccountKind.mitra
                            ? 'Mitra · ${_store.lapaksOf(u).length} lapak'
                            : 'Pelanggan',
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            if (long)
              ShowAllButton(
                expanded: _expanded,
                total: users.length,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            Center(
              child: AdminNote(
                'Menampilkan ${shown.length} dari '
                '${AdminFormat.number(_store.totalUsers)} akun.',
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Nama, email, lalu chip jenis dan status akun.
class _UserInfo extends StatelessWidget {
  const _UserInfo({required this.user, required this.kind});

  final AdminUser user;
  final String kind;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          user.name,
          style: const TextStyle(
            fontSize: AppText.button,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        AdminNote(user.email),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ToneChip(kind, AdminTone.info),
            user.restricted
                ? const ToneChip('Dibatasi', AdminTone.danger)
                : const ToneChip('Aktif', AdminTone.success),
          ],
        ),
      ],
    );
  }
}

/// Detail akun: batasi / pulihkan akses, atau hapus akun secara permanen.
class UserDetailScreen extends StatefulWidget {
  const UserDetailScreen({super.key, required this.user});

  final AdminUser user;

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  final _reason = TextEditingController();
  bool _reasonError = false;

  AdminStore get _store => AdminStore.instance;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
      message:
          '${u.name} tidak akan bisa memakai fitur akun sampai akses '
          'dipulihkan. Akun tidak dihapus.',
      confirmLabel: 'Ya, Batasi',
      danger: true,
    );
    if (!ok || !mounted) return;

    final error = await _store.setRestricted(
      u.id,
      restricted: true,
      reason: _reason.text,
    );
    if (!mounted) return;
    if (error != null) return _snack(error);
    _reason.clear();
    setState(() => _reasonError = false);
    _snack('Akun ${u.name} dibatasi');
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

  Future<void> _deleteAccount(AdminUser u) async {
    if (_reason.text.trim().length < 5) {
      setState(() => _reasonError = true);
      _snack('Tulis alasan penghapusan (minimal 5 huruf)');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      builder: (_) => _DeleteAccountDialog(name: u.name),
    );
    if (ok != true || !mounted) return;

    // Halaman ini ditutup setelah akun terhapus; dialog foto dibuka dari
    // Navigator agar tetap tampil.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final error = await _store.deleteUser(u.id, _reason.text);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Akun ${u.name} dihapus permanen')),
    );
    if (error != null) return;
    if (mounted) navigator.pop();
    await _deletePhotos(navigator, u);
  }

  /// Akunnya sudah terhapus; bila fotonya gagal dihapus, tawarkan coba lagi.
  Future<void> _deletePhotos(NavigatorState navigator, AdminUser u) async {
    while (true) {
      final error = await _store.deleteUserPhotos(u.id);
      if (error == null || !navigator.mounted) return;
      final retry = await showDialog<bool>(
        context: navigator.context,
        barrierDismissible: false,
        barrierColor: AppColors.navy.withValues(alpha: 0.45),
        builder: (ctx) => AlertDialog(
          title: const Text('Foto belum terhapus', style: _dialogTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SelectableText(
                    'Akun ${u.name} sudah dihapus, tetapi sebagian fotonya masih '
                    'tersimpan di server.\n\n$error\n\n'
                    'Jika ditutup, hapus folder ini lewat Storage di Supabase '
                    '(lapak-photos dan news-photos):\n${u.id}',
                  ),
                  const SizedBox(height: 20),
                  _DialogButtons(
                    cancelLabel: 'Tutup',
                    confirm: PrimaryButton(
                      label: 'Coba Lagi',
                      height: 48,
                      onPressed: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (retry != true || !navigator.mounted) return;
    }
  }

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
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final u =
            _store.users.where((u) => u.id == widget.user.id).firstOrNull ??
            widget.user;
        final lapaks = _store.lapaksOf(u);

        return AdminPage(
          title: 'Detail akun',
          showBack: true,
          card: Row(
            children: [
              InitialsAvatar(name: u.name, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: _UserInfo(user: u, kind: u.kindLabel),
              ),
            ],
          ),
          children: [
            if (u.restricted && (u.restrictionReason ?? '').isNotEmpty)
              AdminInfoBox(
                title: 'Alasan pembatasan',
                body: u.restrictionReason!,
                tone: AdminTone.danger,
              ),
            if (u.kind == AccountKind.mitra)
              SectionCard(
                title: 'Lapak milik akun',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (lapaks.isEmpty) const AdminNote('Belum ada lapak.'),
                    for (final (i, s) in lapaks.indexed) ...[
                      if (i > 0) const SizedBox(height: 10),
                      AdminQuoteBox(
                        child: AdminTitleRow(
                          title: s.name,
                          subtitle: s.typeLabel,
                          chip: ToneChip(
                            _lapakStatus(s),
                            ToneChip.submission(s.status).tone,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            SectionCard(
              title: 'Tindakan akun',
              subtitle: u.restricted
                  ? 'Pulihkan akses jika pembatasan sudah tidak diperlukan.'
                  : 'Pembatasan bersifat sementara dan bisa dipulihkan. '
                        'Alasan wajib diisi.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    hint: 'Tulis alasan tindakan...',
                    controller: _reason,
                    keyboardType: TextInputType.multiline,
                    minLines: 2,
                    maxLines: 4,
                  ),
                  const NotePrivacyHint(),
                  if (_reasonError)
                    const AdminFieldError(
                      'Alasan wajib diisi (minimal 5 huruf).',
                    ),
                  const SizedBox(height: 16),
                  if (u.restricted)
                    PrimaryButton(
                      label: 'Pulihkan Akses',
                      onPressed: () => _restore(u),
                    )
                  else
                    DangerOutlineButton(
                      label: 'Tinjau Pembatasan',
                      onPressed: () => _restrict(u),
                    ),
                  const Divider(height: 41, color: AppColors.border),
                  const Text(
                    'Hapus akun permanen',
                    style: TextStyle(
                      fontSize: AppText.button,
                      fontWeight: FontWeight.w800,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const AdminNote(
                    'Menghapus akun beserta lapak dan datanya. Tidak bisa '
                    'dibatalkan — jika hanya ingin menghentikan akses, gunakan '
                    'pembatasan.',
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Hapus Akun Permanen',
                    leadingIcon: Icons.delete_forever_outlined,
                    danger: true,
                    onPressed: () => _deleteAccount(u),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

const _dialogTitle = TextStyle(
  fontSize: AppText.section,
  fontWeight: FontWeight.w700,
  color: AppColors.navy,
);

/// Tombol batal (mengembalikan `false`) dan [confirm] berdampingan.
class _DialogButtons extends StatelessWidget {
  const _DialogButtons({required this.cancelLabel, required this.confirm});

  final String cancelLabel;
  final PrimaryButton confirm;

  @override
  Widget build(BuildContext context) {
    return ButtonPair(
      labels: [cancelLabel, confirm.label],
      first: SecondaryButton(
        label: cancelLabel,
        height: 48,
        onPressed: () => Navigator.pop(context, false),
      ),
      second: confirm,
    );
  }
}

/// Konfirmasi berlapis: ketik HAPUS agar tidak terhapus karena salah tekan.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.name});

  final String name;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = _typed.text.trim().toUpperCase() == 'HAPUS';

    return AlertDialog(
      title: const Text('Hapus Akun Permanen?', style: _dialogTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Akun ${widget.name} beserta lapak dan datanya akan dihapus '
                'permanen. Tindakan ini TIDAK bisa dibatalkan.',
                style: const TextStyle(height: 1.5),
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Ketik HAPUS untuk melanjutkan:',
                hint: 'HAPUS',
                controller: _typed,
              ),
              const SizedBox(height: 20),
              _DialogButtons(
                cancelLabel: 'Batal',
                confirm: PrimaryButton(
                  label: 'Hapus Permanen',
                  height: 48,
                  danger: true,
                  onPressed: confirmed
                      ? () => Navigator.pop(context, true)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
