import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../models/review.dart';
import 'reviews_repository.dart';

/// Ulasan per lapak dari server, dipakai bersama oleh Detail Lapak (pelanggan)
/// dan layar Mitra.
class ReviewsStore extends ChangeNotifier {
  ReviewsStore._();

  static final ReviewsStore instance = ReviewsStore._();

  final Map<String, List<Review>> _byLapak = {};
  final Map<String, String> _errors = {};

  /// Terbaru di atas; `null` jika belum berhasil dimuat.
  List<Review>? forLapak(String lapakId) => _byLapak[lapakId];

  /// Keterangan saat [forLapak] masih `null`.
  String statusFor(String lapakId) => _errors[lapakId] ?? 'Memuat ulasan…';

  Future<void> load(String lapakId) async {
    try {
      _byLapak[lapakId] = await ReviewsRepository.forLapak(lapakId);
      _errors.remove(lapakId);
    } catch (e) {
      _errors[lapakId] = AuthService.messageFor(e);
    }
    notifyListeners();
  }

  /// Mengembalikan `null` jika berhasil, atau pesan kesalahan.
  Future<String?> add(
    String lapakId, {
    required int rating,
    required String text,
  }) async {
    try {
      await ReviewsRepository.add(lapakId: lapakId, rating: rating, text: text);
    } catch (e) {
      return AuthService.messageFor(e);
    }
    await load(lapakId);
    return null;
  }
}
