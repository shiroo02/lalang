import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/text_width.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';

/// Daftar yang melebihi jumlah ini diringkas, dengan tombol "Lihat semua".
const int kAdminCollapsedCount = 10;

/// Kerangka semua layar admin: hero, [card] yang menimpa hero, lalu
/// [children]. Garis memuat dan pesan gagal memuat ikut ditampilkan.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.cardPadding = const EdgeInsets.all(20),
    required this.card,
    this.children = const [],
  });

  final String title;
  final String? subtitle;

  /// `false` untuk tab: kiri atas berisi "Lalang Admin", kanan muat ulang.
  final bool showBack;
  final EdgeInsets cardPadding;
  final Widget card;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    LalangHero(
                      height: 0,
                      showBack: showBack,
                      leading: showBack ? null : const HeroChip('Lalang Admin'),
                      trailing: showBack
                          ? null
                          : CircleIconButton(
                              icon: Icons.refresh,
                              tooltip: 'Muat ulang data',
                              onPressed: store.load,
                            ),
                      title: Text(title),
                      subtitle: subtitle,
                    ),
                    ElevatedFormCard(padding: cardPadding, child: card),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListenableBuilder(
                            listenable: store,
                            builder: (_, __) =>
                                store.loaded && store.error != null
                                ? const Padding(
                                    padding: EdgeInsets.only(bottom: 16),
                                    child: AdminLoadError(),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          for (final child in children) ...[
                            child,
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ListenableBuilder(
              listenable: store,
              builder: (_, __) => SizedBox(
                height: 3,
                child: store.working ? const LinearProgressIndicator() : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pesan gagal memuat + "Coba Lagi".
class AdminLoadError extends StatelessWidget {
  const AdminLoadError({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    return Row(
      children: [
        const Icon(Icons.cloud_off_outlined, color: AppColors.error),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            store.error ?? '',
            style: const TextStyle(
              fontSize: AppText.body,
              color: AppColors.navy,
            ),
          ),
        ),
        TextButton(onPressed: store.load, child: const Text('Coba Lagi')),
      ],
    );
  }
}

/// Tombol "Lihat semua (N)" / "Tampilkan lebih sedikit" di bawah daftar.
class ShowAllButton extends StatelessWidget {
  const ShowAllButton({
    super.key,
    required this.expanded,
    required this.total,
    required this.onTap,
  });

  final bool expanded;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      iconAlignment: IconAlignment.end,
      style: TextButton.styleFrom(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(48),
        shape: const StadiumBorder(),
      ),
      icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, size: 20),
      label: Text(
        expanded ? 'Tampilkan lebih sedikit' : 'Lihat semua ($total)',
      ),
    );
  }
}

/// Judul daftar di antara kartu: judul dan jumlah.
class AdminListTitle extends StatelessWidget {
  const AdminListTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: AppText.section,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          AdminNote(subtitle),
        ],
      ),
    );
  }
}

/// Teks keterangan abu-abu.
class AdminNote extends StatelessWidget {
  const AdminNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: AppText.caption,
      height: 1.45,
      color: AppColors.textSecondary,
    ),
  );
}

/// Satu baris daftar yang membuka halaman detail.
class AdminListCard extends StatelessWidget {
  const AdminListCard({super.key, required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      ),
    );
  }
}

/// Judul (+ keterangan) di kiri, chip status di kanan.
class AdminTitleRow extends StatelessWidget {
  const AdminTitleRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    required this.chip,
    this.large = false,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget chip;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 14)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: large ? AppText.title : AppText.button,
                  height: 1.25,
                  fontWeight: large ? FontWeight.w800 : FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                AdminNote(subtitle!),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Chip panjang (mis. alasan laporan) turun baris.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: chip,
        ),
      ],
    );
  }
}

/// Kaki kartu daftar: garis, keterangan di kiri, tautan di kanan.
class AdminCardFooter extends StatelessWidget {
  const AdminCardFooter({super.key, required this.note, required this.action});

  final String note;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 25, color: AppColors.border),
        Row(
          children: [
            Expanded(child: AdminNote(note)),
            const SizedBox(width: 12),
            Text(
              action,
              style: const TextStyle(
                fontSize: AppText.body,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Pilihan tunggal berupa segmen dalam satu pil.
class SegmentTabs extends StatelessWidget {
  const SegmentTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  static const _style = TextStyle(
    fontSize: AppText.caption,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, c) {
            // Lebar mengikuti teks; turun baris bila tidak muat sebaris.
            final widths = [
              for (final l in labels) textWidth(context, l, _style) + 8,
            ];
            final spare = c.maxWidth - widths.reduce((a, b) => a + b);
            final extra = spare > 0 ? spare / labels.length : 20.0;
            return SizedBox(
              width: double.infinity,
              child: Wrap(
                children: [
                  for (final (i, label) in labels.indexed)
                    SizedBox(
                      // Dibulatkan ke bawah agar jumlahnya tidak melewati baris.
                      width: (widths[i] + extra).floorToDouble(),
                      child: _segment(label, i),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _segment(String label, int i) {
    return Semantics(
      button: true,
      selected: i == selected,
      child: Material(
        color: i == selected ? AppColors.primary : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(i),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              style: _style.copyWith(
                color: i == selected ? Colors.white : AppColors.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Peringatan di bawah setiap kolom catatan admin: catatan terlihat oleh
/// mitra/pengguna, tersimpan di riwayat, dan bisa ikut diekspor.
class NotePrivacyHint extends StatelessWidget {
  const NotePrivacyHint({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.privacy_tip_outlined, size: 16, color: AppColors.warning),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Jangan menulis nomor telepon atau data pribadi.',
              style: TextStyle(
                fontSize: AppText.caption,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Teks merah di bawah isian; tebal bila baru saja dilanggar.
class AdminFieldError extends StatelessWidget {
  const AdminFieldError(this.text, {super.key, this.strong = true});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: AppText.caption,
          fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
          color: AppColors.error,
        ),
      ),
    );
  }
}

enum AdminTone {
  info(AppColors.primary, AppColors.primaryLight),
  success(AppColors.success, AppColors.successLight),
  warning(AppColors.warning, AppColors.warningLight),
  danger(AppColors.error, AppColors.errorLight),
  neutral(AppColors.textSecondary, AppColors.fieldFill);

  const AdminTone(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

/// Chip status berwarna sesuai [tone].
class ToneChip extends StatelessWidget {
  const ToneChip(this.label, this.tone, {super.key});

  /// Status pengajuan: Menunggu, Disetujui, Ditolak.
  ToneChip.submission(SubmissionStatus status, {super.key})
    : label = switch (status) {
        SubmissionStatus.pending => 'Menunggu',
        SubmissionStatus.approved => 'Disetujui',
        SubmissionStatus.rejected => 'Ditolak',
      },
      tone = switch (status) {
        SubmissionStatus.pending => AdminTone.warning,
        SubmissionStatus.approved => AdminTone.success,
        SubmissionStatus.rejected => AdminTone.danger,
      };

  final String label;
  final AdminTone tone;

  @override
  Widget build(BuildContext context) => StatusChip(
    label: label,
    foreground: tone.foreground,
    background: tone.background,
  );
}

/// Kotak informasi berwarna; nada info memakai `InfoBanner`.
class AdminInfoBox extends StatelessWidget {
  const AdminInfoBox({
    super.key,
    required this.title,
    required this.body,
    this.tone = AdminTone.info,
  });

  final String title;
  final String body;
  final AdminTone tone;

  @override
  Widget build(BuildContext context) {
    if (tone == AdminTone.info) return InfoBanner(title: title, text: body);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.foreground.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              color: tone.foreground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              fontSize: AppText.body,
              height: 1.45,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak abu-abu di dalam kartu (kutipan laporan, lapak milik akun).
class AdminQuoteBox extends StatelessWidget {
  const AdminQuoteBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Tombol garis merah (aksi berisiko: tolak, sembunyikan, batasi).
class DangerOutlineButton extends StatelessWidget {
  const DangerOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 56),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          // Dari tema, agar tetap memakai Inter.
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: AppText.button,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label, maxLines: 2, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Label kecil di atas nilai (Pemilik / WhatsApp usaha / ...).
class LabeledValue extends StatelessWidget {
  const LabeledValue({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminNote(label),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// Konfirmasi lalu menghapus satu baris; snackbar berhasil punya "Urungkan".
Future<void> confirmDeleteRow(
  BuildContext context, {
  required String table,
  required String id,
  required String title,
  required String message,
  required String done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  void snack(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));

  final ok = await showConfirmDialog(
    context,
    icon: Icons.delete_outline,
    title: title,
    message: message,
    confirmLabel: 'Ya, Hapus',
    danger: true,
  );
  if (!ok) return;

  final store = AdminStore.instance;
  final (error, row) = await store.deleteRow(table, id);
  if (row == null) return snack(error ?? 'Gagal menghapus. Coba lagi.');

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(done),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () async {
            final error = await store.restoreRow(table, row);
            if (error != null) snack(error);
          },
        ),
      ),
    );
}
