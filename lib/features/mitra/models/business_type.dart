import 'package:flutter/material.dart';

/// Jenis usaha saat mendaftar sebagai Mitra.
enum BusinessType { fixed, roaming }

extension BusinessTypeInfo on BusinessType {
  String get title => this == BusinessType.fixed
      ? 'Toko Fisik / Stand'
      : 'Jasa / Pedagang Keliling';

  String get subtitle => this == BusinessType.fixed
      ? '(Lokasi Tetap)'
      : '(Lokasi Berpindah)';

  IconData get icon => this == BusinessType.fixed
      ? Icons.storefront_outlined
      : Icons.local_shipping_outlined;
}
