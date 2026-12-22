import '../../../core/backend/storage_urls.dart';
import '../../../core/utils/formatters.dart';
import '../../mitra/data/lapak_mapper.dart';
import '../models/business_category.dart';
import '../models/umkm.dart';

/// Mengubah baris database menjadi [Umkm] untuk tampilan pelanggan (murni,
/// mudah dites). [photoUrl] bisa diganti pada tes agar tidak memerlukan
/// koneksi Supabase.
class UmkmMapper {
  UmkmMapper._();

  /// "0812…" → "62812…"
  static String? internationalWa(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    return digits;
  }

  static List<DayHours> hoursFrom(Object? raw) {
    final rows = [
      for (final e in (raw as List<dynamic>? ?? const []))
        Map<String, dynamic>.from(e as Map),
    ];
    return [
      for (final d in LapakMapper.scheduleFrom(rows))
        DayHours(
          d.name,
          d.active
              ? '${Formatters.time(d.open)}–${Formatters.time(d.close)}'
              : 'Libur',
        ),
    ];
  }

  static String? _text(Object? v) {
    final s = (v as String?)?.trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  /// Baris hasil RPC `nearby_lapak`.
  static Umkm fromNearbyRow(
    Map<String, dynamic> r, {
    required BusinessCategory category,
    String Function(String path)? photoUrl,
  }) {
    final url = photoUrl ?? StorageUrls.lapakPhoto;
    final cover = r['cover_path'] as String?;

    return Umkm(
      id: r['id'] as String,
      name: r['name'] as String,
      tagline: (r['category_name'] as String?) ?? category.label,
      category: category,
      distanceMeters: ((r['distance_m'] as num?) ?? 0).round(),
      rating: ((r['avg_rating'] as num?) ?? 0).toDouble(),
      reviewCount: ((r['review_count'] as num?) ?? 0).toInt(),
      statusLabel: (r['is_open'] as bool? ?? false) ? 'Buka' : 'Tutup',
      photoAssets: const <String>[],
      photoUrls: cover == null ? const [] : [url(cover)],
      address: _text(r['address']),
      description: _text(r['description']),
      priceMin: (r['price_min'] as num?)?.toInt(),
      priceMax: (r['price_max'] as num?)?.toInt(),
      waNumber: internationalWa(r['whatsapp'] as String?),
      latitude: (r['lat'] as num?)?.toDouble(),
      longitude: (r['lon'] as num?)?.toDouble(),
      approvedAt: DateTime.tryParse('${r['approved_at'] ?? ''}')?.toLocal(),
    );
  }

  /// Baris `lapak` lengkap (dengan `hours` dan `photos`) untuk Detail Lapak.
  /// [rating]: baris `lapak_ratings` (avg_rating, review_count) bila ada.
  static Umkm fromLapakRow(
    Map<String, dynamic> row, {
    required BusinessCategory category,
    Map<String, dynamic>? rating,
    double? distanceMeters,
    String Function(String path)? photoUrl,
  }) {
    final url = photoUrl ?? StorageUrls.lapakPhoto;
    final photos = [
      for (final e in (row['photos'] as List<dynamic>? ?? const []))
        Map<String, dynamic>.from(e as Map),
    ]..sort((a, b) =>
        ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0));

    return Umkm(
      id: row['id'] as String,
      name: row['name'] as String,
      tagline: category.label,
      category: category,
      distanceMeters: (distanceMeters ?? 0).round(),
      rating: ((rating?['avg_rating'] as num?) ?? 0).toDouble(),
      reviewCount: ((rating?['review_count'] as num?) ?? 0).toInt(),
      statusLabel: (row['is_open'] as bool? ?? false) ? 'Buka' : 'Tutup',
      photoAssets: const <String>[],
      photoUrls: [for (final p in photos) url(p['path'] as String)],
      address: _text(row['address']),
      description: _text(row['description']),
      priceMin: (row['price_min'] as num?)?.toInt(),
      priceMax: (row['price_max'] as num?)?.toInt(),
      waNumber: internationalWa(row['whatsapp'] as String?),
      hours: hoursFrom(row['hours']),
      latitude: (row['lat'] as num?)?.toDouble(),
      longitude: (row['lon'] as num?)?.toDouble(),
      approvedAt: DateTime.tryParse('${row['approved_at'] ?? ''}')?.toLocal(),
    );
  }
}
