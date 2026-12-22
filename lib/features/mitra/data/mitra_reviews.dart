import '../../customer/data/reviews_store.dart';
import '../models/lapak.dart';
import 'lapak_umkm_link.dart';

class MitraReview {
  const MitraReview({
    required this.name,
    required this.rating,
    required this.text,
    required this.postedAt,
  });

  final String name;
  final int rating; // 1..5
  final String text;
  final DateTime postedAt;
}

class _Seed {
  const _Seed(this.name, this.rating, this.text, this.ago);

  final String name;
  final int rating;
  final String text;
  final Duration ago;
}

/// Ulasan untuk satu lapak, dilihat dari sisi Mitra: data contoh + ulasan yang
/// ditulis pelanggan di aplikasi ini.
/// TODO: implement backend — ambil ulasan lapak dari Supabase.
class MitraReviews {
  MitraReviews._();

  static const Map<String, List<_Seed>> _seeds = {
    '1': [
      _Seed(
        'Dina',
        5,
        'Sembakonya lengkap dan penjualnya ramah. Lokasinya juga mudah '
            'ditemukan.',
        Duration(hours: 2),
      ),
      _Seed(
        'Bima',
        4,
        'Harga cukup bersahabat. Akan lebih membantu kalau foto barangnya '
            'ditambah.',
        Duration(days: 1, hours: 2),
      ),
      _Seed(
        'Sinta',
        5,
        'Pilihan kebutuhan hariannya lengkap. Senang ada toko yang dekat '
            'rumah.',
        Duration(days: 2, hours: 3),
      ),
      _Seed(
        'Rizal',
        4,
        'Pelayanannya cepat. Semoga daftar harga barang bisa lebih sering '
            'diperbarui.',
        Duration(days: 4),
      ),
      _Seed(
        'Nadia',
        5,
        'Barangnya tertata rapi dan mudah dicari. Akan mampir lagi.',
        Duration(days: 5),
      ),
      _Seed(
        'Agus',
        4,
        'Titik lokasinya pas, jadi mudah ditemukan. Terima kasih!',
        Duration(days: 7),
      ),
    ],
  };

  /// Terbaru di atas.
  static List<MitraReview> forLapak(Lapak lapak) {
    final now = DateTime.now();
    final list = <MitraReview>[
      for (final s in _seeds[lapak.id] ?? const <_Seed>[])
        MitraReview(
          name: s.name,
          rating: s.rating,
          text: s.text,
          postedAt: now.subtract(s.ago),
        ),
      for (final r
          in ReviewsStore.instance.entriesFor(LapakUmkmLink.umkmIdFor(lapak)))
        MitraReview(
          name: r.authorName,
          rating: r.rating,
          text: r.text,
          postedAt: r.postedAt,
        ),
    ];
    list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    return list;
  }
}
