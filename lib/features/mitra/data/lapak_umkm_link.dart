import '../../../core/utils/formatters.dart';
import '../../customer/data/category_store.dart';
import '../../customer/models/umkm.dart';
import '../models/lapak.dart';

/// Mengubah lapak milik Mitra menjadi tampilan yang dilihat pelanggan
/// (dipakai untuk Pratinjau). Id usaha = id lapak di database.
class LapakUmkmLink {
  LapakUmkmLink._();

  static String umkmIdFor(Lapak lapak) => lapak.id;

  /// "0812…" -> "62812…"
  static String? _international(String digits) {
    if (digits.isEmpty) return null;
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    return digits;
  }

  static Umkm umkmFor(Lapak lapak) {
    final hours = [
      for (final d in lapak.schedule)
        DayHours(
          d.name,
          d.active
              ? '${Formatters.time(d.open)}–${Formatters.time(d.close)}'
              : 'Libur',
        ),
    ];

    return Umkm(
      id: lapak.id,
      name: lapak.name,
      tagline: lapak.category,
      category: CategoryStore.instance.resolve(
        id: lapak.categoryId,
        name: lapak.category,
      ),
      distanceMeters: 0,
      rating: 0,
      statusLabel: lapak.isOpen ? 'Buka' : 'Tutup',
      photoAsset: lapak.photoAsset,
      photoAssets: const <String>[],
      photoBytes: lapak.photos,
      photoUrls: lapak.photoUrls,
      description: lapak.description.isNotEmpty ? lapak.description : null,
      priceMin: lapak.priceMin,
      priceMax: lapak.priceMax,
      waNumber: _international(lapak.whatsapp),
      latitude: lapak.latitude,
      longitude: lapak.longitude,
      hours: hours,
    );
  }
}
