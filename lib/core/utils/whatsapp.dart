import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Pesan template bawaan aplikasi (bukan pesan kosong).
class WhatsAppTemplates {
  WhatsAppTemplates._();

  /// Dari halaman detail lapak.
  static String general(String lapakName) =>
      'Halo $lapakName, saya menemukan usaha Anda lewat aplikasi Lalang. '
      'Boleh saya bertanya tentang produk/layanannya?';

  /// Dari layar Kabar Lapak.
  static String news(String lapakName, String title) =>
      'Halo $lapakName, saya melihat kabar "$title" di aplikasi Lalang. '
      'Apakah masih tersedia?';
}

class WhatsAppLauncher {
  WhatsAppLauncher._();

  /// "0812…" → "62812…"; mengembalikan null jika nomor kosong.
  static String? normalize(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    if (digits.startsWith('8')) return '62$digits';
    return digits;
  }

  /// Membuka WhatsApp langsung ke chat [number] dengan teks [message] terisi.
  /// TODO: implement backend — catat "Klik WA" untuk statistik Mitra.
  static Future<void> open(
    BuildContext context, {
    required String? number,
    required String message,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final phone = normalize(number);

    if (phone == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nomor WhatsApp lapak belum tersedia')),
      );
      return;
    }

    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        messenger.showSnackBar(
          const SnackBar(content: Text('WhatsApp tidak bisa dibuka')),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('WhatsApp tidak bisa dibuka')),
      );
    }
  }
}
