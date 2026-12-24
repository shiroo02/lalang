import 'package:flutter/material.dart';

import '../data/category_store.dart';
import 'business_category.dart';

/// Tiga kelompok di Home: Toko, UMKM, Jasa.
enum HomeCategory { toko, umkm, jasa }

extension HomeCategoryInfo on HomeCategory {
  String get title {
    switch (this) {
      case HomeCategory.toko:
        return 'Toko';
      case HomeCategory.umkm:
        return 'UMKM';
      case HomeCategory.jasa:
        return 'Jasa';
    }
  }

  String get subtitle {
    switch (this) {
      case HomeCategory.toko:
        return 'Belanja harian dekat rumah';
      case HomeCategory.umkm:
        return 'Rasa lokal favoritmu';
      case HomeCategory.jasa:
        return 'Tetangga siap bantu';
    }
  }

  IconData get icon {
    switch (this) {
      case HomeCategory.toko:
        return Icons.storefront_outlined;
      case HomeCategory.umkm:
        return Icons.coffee_outlined;
      case HomeCategory.jasa:
        return Icons.handshake_outlined;
    }
  }

  /// Kelompok di database: 'toko' | 'umkm' | 'jasa'.
  String get dbGroup => name;

  /// Kategori (dari database) yang termasuk dalam kelompok ini.
  List<BusinessCategory> get categories =>
      CategoryStore.instance.forHomeGroup(dbGroup);
}
