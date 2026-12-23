import 'package:flutter/material.dart';

import '../../../core/widgets/confirm_dialog.dart';
import '../data/lapak_store.dart';
import '../models/lapak.dart';
import 'screens/add_lapak_screen.dart';
import 'screens/live_gps_screen.dart';
import 'widgets/business_type_sheet.dart';

/// Aksi lapak yang dipakai bersama oleh Home Mitra dan Lapak Saya.
class LapakActions {
  LapakActions._();

  static void snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Buka/tutup lapak. Dialog konfirmasi SELALU muncul dulu; status baru
  /// berubah hanya jika pengguna menekan tombol konfirmasi.
  static Future<void> toggleOpen(
    BuildContext context,
    Lapak lapak,
    bool wantOpen,
  ) async {
    final store = LapakStore.instance;

    if (wantOpen &&
        LapakRules.requireApprovalToOpen &&
        lapak.status != LapakStatus.approved) {
      snack(
        context,
        lapak.status == LapakStatus.rejected
            ? 'Verifikasi ditolak. Perbarui lapak dan ajukan ulang agar bisa '
                'dibuka.'
            : 'Lapak masih ditinjau admin. Kamu bisa membukanya setelah '
                'disetujui.',
      );
      return;
    }

    if (wantOpen) {
      final other = store.items
          .where((l) => l.isOpen && l.id != lapak.id)
          .firstOrNull;

      final confirmed = await showConfirmDialog(
        context,
        icon: Icons.repeat,
        title: 'Buka Lapak Ini?',
        message: other != null
            ? 'Membuka ${lapak.name} akan otomatis menutup ${other.name} '
                'yang saat ini sedang buka. Lanjutkan?'
            : '${lapak.name} akan tampil sebagai buka di peta pelanggan. '
                'Lanjutkan?',
        confirmLabel:
            other != null ? 'Ya, Pindahkan Status Buka' : 'Ya, Buka Lapak',
      );
      if (!confirmed || !context.mounted) return;

      final error = await store.setOpen(lapak.id, true);
      if (!context.mounted) return;
      if (error != null) {
        snack(context, error);
        return;
      }

      if (lapak.type == LapakType.roaming) {
        openLiveGps(context, lapak, closedLapakName: other?.name);
      }
    } else {
      final confirmed = await showConfirmDialog(
        context,
        icon: Icons.storefront_outlined,
        title: 'Tutup Lapak Ini?',
        message: '${lapak.name} akan ditutup dan tidak tampil sebagai buka '
            'di peta pelanggan. Lanjutkan?',
        confirmLabel: 'Ya, Tutup Lapak',
      );
      if (!confirmed || !context.mounted) return;

      final error = await store.setOpen(lapak.id, false);
      if (!context.mounted) return;
      if (error != null) snack(context, error);
    }
  }

  static void openLiveGps(
    BuildContext context,
    Lapak lapak, {
    String? closedLapakName,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LiveGpsScreen(
          lapakName: lapak.name,
          lapakId: lapak.id,
          closedLapakName: closedLapakName,
        ),
      ),
    );
  }

  static Future<void> addLapak(BuildContext context) async {
    final store = LapakStore.instance;
    if (!store.canAdd) {
      snack(context, 'Maksimal ${LapakRules.maxPerAccount} lapak per akun');
      return;
    }
    final type = await showBusinessTypeSheet(context);
    if (type == null || !context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddLapakScreen(
          draftNumber: store.items.length + 1,
          type: type,
        ),
      ),
    );
  }

  static void edit(
    BuildContext context,
    Lapak lapak, {
    bool focusPhotos = false,
    bool focusHours = false,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddLapakScreen(
          initial: lapak,
          focusPhotos: focusPhotos,
          focusHours: focusHours,
        ),
      ),
    );
  }

  static Future<void> delete(BuildContext context, Lapak lapak) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.delete_outline,
      title: 'Hapus Lapak Ini?',
      message: '${lapak.name} akan dihapus dan tidak bisa dikembalikan. '
          'Lanjutkan?',
      confirmLabel: 'Ya, Hapus Lapak',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;

    final error = await LapakStore.instance.remove(lapak);
    if (!context.mounted) return;
    snack(context, error ?? 'Lapak dihapus');
  }
}
