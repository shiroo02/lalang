import 'dart:typed_data';

import '../../../core/backend/storage_urls.dart';
import 'day_schedule.dart';

enum LapakStatus {
  approved('Disetujui'),
  pending('Menunggu verifikasi'),
  rejected('Ditolak');

  const LapakStatus(this.label);

  final String label;
}

enum LapakType {
  fixed('Lokasi tetap'),
  roaming('Mode keliling');

  const LapakType(this.label);

  final String label;
}

class Lapak {
  const Lapak({
    required this.id,
    required this.name,
    required this.category,
    required this.status,
    required this.type,
    this.categoryId,
    this.isOpen = false,
    this.views = 0,
    this.routeClicks = 0,
    this.waClicks = 0,
    this.rejectionReason,
    this.description = '',
    this.whatsapp = '',
    this.priceMin,
    this.priceMax,
    this.schedule = const [],
    this.latitude,
    this.longitude,
    this.photos = const [],
    this.photoPaths = const [],
  });

  final String id;
  final String name;

  /// Nama kategori (dari tabel `categories`).
  final String category;
  final String? categoryId;
  final LapakStatus status;
  final LapakType type;
  final bool isOpen;

  /// Total 7 hari terakhir.
  final int views;
  final int routeClicks;
  final int waClicks;
  final String? rejectionReason;

  // Detail yang diisi di form Tambah/Edit Lapak
  final String description;
  final String whatsapp;
  final int? priceMin;
  final int? priceMax;
  final List<DaySchedule> schedule;
  final double? latitude;
  final double? longitude;

  /// Foto baru yang belum diunggah (hanya di memori).
  final List<Uint8List> photos;

  /// Path foto yang sudah tersimpan di Supabase Storage (berurutan).
  final List<String> photoPaths;

  /// Alamat publik foto tersimpan (berurutan).
  List<String> get photoUrls => [
        for (final p in photoPaths) StorageUrls.lapakPhoto(p),
      ];

  /// Alamat foto sampul (foto pertama yang tersimpan), jika ada.
  String? get coverUrl =>
      photoPaths.isEmpty ? null : StorageUrls.lapakPhoto(photoPaths.first);

  Lapak copyWith({
    String? name,
    String? category,
    String? categoryId,
    LapakStatus? status,
    bool? isOpen,
    String? rejectionReason,
    bool clearRejection = false,
    String? description,
    String? whatsapp,
    int? priceMin,
    int? priceMax,
    List<DaySchedule>? schedule,
    double? latitude,
    double? longitude,
    List<Uint8List>? photos,
    List<String>? photoPaths,
  }) {
    return Lapak(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      status: status ?? this.status,
      type: type,
      isOpen: isOpen ?? this.isOpen,
      views: views,
      routeClicks: routeClicks,
      waClicks: waClicks,
      rejectionReason:
          clearRejection ? null : (rejectionReason ?? this.rejectionReason),
      description: description ?? this.description,
      whatsapp: whatsapp ?? this.whatsapp,
      priceMin: priceMin ?? this.priceMin,
      priceMax: priceMax ?? this.priceMax,
      schedule: schedule ?? this.schedule,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      photos: photos ?? this.photos,
      photoPaths: photoPaths ?? this.photoPaths,
    );
  }
}
