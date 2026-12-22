import 'dart:typed_data';

import 'business_category.dart';

/// Jam buka satu hari, contoh: ("Senin", "08.00–20.00").
class DayHours {
  const DayHours(this.day, this.hours);

  final String day;
  final String hours;
}

class Umkm {
  const Umkm({
    required this.id,
    required this.name,
    required this.tagline,
    required this.category,
    required this.distanceMeters,
    required this.rating,
    this.statusLabel = 'Buka',
    this.priceFrom,
    this.photoAsset,
    this.address,
    this.description,
    this.priceMin,
    this.priceMax,
    this.waNumber,
    this.photoAssets = const [],
    this.hours = const [],
    this.reviewCount = 0,
    this.photoBytes = const [],
    this.photoUrls = const [],
    this.approvedAt,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String tagline;
  final BusinessCategory category;
  final int distanceMeters;
  final double rating;

  /// "Buka" / "Siap bantu".
  final String statusLabel;

  /// Contoh: "Mulai 10rb".
  final String? priceFrom;
  final String? photoAsset;

  // ---- Detail lapak ----
  final String? address;
  final String? description;
  final int? priceMin;
  final int? priceMax;

  /// Format internasional tanpa "+", contoh: 6281234567890.
  final String? waNumber;
  final List<String> photoAssets;
  final List<DayHours> hours;
  final int reviewCount;

  /// Foto hasil unggah (mis. pratinjau lapak Mitra); diutamakan dari asset.
  final List<Uint8List> photoBytes;

  /// Alamat foto di jaringan (Supabase Storage).
  final List<String> photoUrls;

  /// Kapan lapak disetujui admin (untuk "baru buka").
  final DateTime? approvedAt;

  /// Koordinat usaha (jika diketahui) — dipakai peta & rute.
  final double? latitude;
  final double? longitude;

  /// Salinan dengan jarak baru (mis. hasil perhitungan Haversine).
  /// Foto sampul dari jaringan (Supabase Storage), jika ada.
  String? get coverUrl => photoUrls.isEmpty ? null : photoUrls.first;

  Umkm copyWith({int? distanceMeters, double? latitude, double? longitude}) {
    return Umkm(
      id: id,
      name: name,
      tagline: tagline,
      category: category,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      rating: rating,
      statusLabel: statusLabel,
      priceFrom: priceFrom,
      photoAsset: photoAsset,
      address: address,
      description: description,
      priceMin: priceMin,
      priceMax: priceMax,
      waNumber: waNumber,
      photoAssets: photoAssets,
      hours: hours,
      reviewCount: reviewCount,
      photoBytes: photoBytes,
      photoUrls: photoUrls,
      approvedAt: approvedAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}
