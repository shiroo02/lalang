import 'package:flutter/material.dart';

enum CategoryGroup { umkm, jasa }

/// Kategori usaha. Datanya dikelola admin di database (tabel `categories`);
/// kelas ini hanya bentuk tampilannya (nama, ikon, kelompok).
class BusinessCategory {
  const BusinessCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.group,
    this.dbGroup = 'umkm',
    this.iconUrl,
  });

  /// Dari baris tabel `categories`. [group]: 'toko' | 'umkm' | 'jasa'.
  factory BusinessCategory.fromDb({
    required String id,
    required String name,
    required String group,
    String? iconUrl,
  }) {
    return BusinessCategory(
      id: id,
      label: name,
      icon: iconFor(name, group),
      group: group == 'jasa' ? CategoryGroup.jasa : CategoryGroup.umkm,
      dbGroup: group,
      iconUrl: iconUrl,
    );
  }

  final String id;
  final String label;
  final IconData icon;
  final CategoryGroup group;

  /// Kelompok di database: 'toko' | 'umkm' | 'jasa'.
  final String dbGroup;

  /// Ikon unggahan admin; null = pakai [icon].
  final String? iconUrl;

  /// Cadangan jika kategori sebuah lapak tidak ditemukan (mis. sudah dihapus).
  static const toko = BusinessCategory(
    id: 'toko',
    label: 'Toko',
    icon: Icons.storefront_outlined,
    group: CategoryGroup.umkm,
    dbGroup: 'toko',
  );

  /// Ikon dipilih dari kata kunci nama kategori, lalu dari kelompoknya.
  static IconData iconFor(String name, String group) {
    final n = name.toLowerCase();
    bool has(List<String> words) => words.any(n.contains);

    if (has(['kopi'])) return Icons.coffee_outlined;
    if (has(['laundry', 'cuci'])) return Icons.local_laundry_service_outlined;
    if (has(['sepatu'])) return Icons.snowshoeing_outlined;
    if (has(['servis', 'teknisi', 'elektronik', 'reparasi', 'bengkel'])) {
      return Icons.build_outlined;
    }
    if (has(['salon', 'barber', 'pangkas', 'cukur'])) return Icons.content_cut;
    if (has(['roti', 'kue'])) return Icons.bakery_dining_outlined;
    if (has(['minum', 'jus', 'es '])) return Icons.local_cafe_outlined;
    if (has(['buah', 'sayur'])) return Icons.eco_outlined;
    if (has(['pakaian', 'baju', 'kain', 'konveksi'])) {
      return Icons.checkroom_outlined;
    }
    if (has(['makan', 'warung', 'jajan', 'bakso', 'nasi', 'kuliner'])) {
      return Icons.rice_bowl_outlined;
    }
    if (has(['sembako', 'kelontong', 'toko', 'mart'])) {
      return Icons.storefront_outlined;
    }
    switch (group) {
      case 'toko':
        return Icons.storefront_outlined;
      case 'jasa':
        return Icons.handyman_outlined;
      default:
        return Icons.restaurant_outlined;
    }
  }
}
