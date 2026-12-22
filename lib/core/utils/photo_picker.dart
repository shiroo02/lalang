import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'photo_compressor.dart';

class PhotoPickResult {
  const PhotoPickResult(this.photos, this.skipped);

  /// Foto yang sudah dikompres (JPEG, di bawah 1 MB).
  final List<Uint8List> photos;

  /// Jumlah foto yang dilewati (terlalu besar / tidak bisa diproses).
  final int skipped;
}

/// Memilih foto dari galeri (maksimal [free], bisa beberapa sekaligus), lalu
/// mengompresnya agar di bawah batas 1 MB server.
/// Melempar exception jika galeri tidak bisa dibuka — tangkap di pemanggil.
Future<PhotoPickResult> pickPhotos({
  required int free,
  int maxRawBytes = 25 * 1024 * 1024,
}) async {
  final picker = ImagePicker();
  final List<XFile> files;

  if (free == 1) {
    // pickMultiImage(limit:) mensyaratkan limit >= 2.
    final one = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 2400,
    );
    files = one == null ? const [] : [one];
  } else {
    files = await picker.pickMultiImage(
      imageQuality: 90,
      maxWidth: 2400,
      limit: free,
    );
  }

  final photos = <Uint8List>[];
  var skipped = 0;
  for (final file in files.take(free)) {
    final raw = await file.readAsBytes();
    if (raw.length > maxRawBytes) {
      skipped++;
      continue;
    }
    try {
      final jpeg = await PhotoCompressor.toJpeg(raw);
      if (jpeg.length > PhotoCompressor.serverLimitBytes) {
        skipped++;
      } else {
        photos.add(jpeg);
      }
    } catch (_) {
      skipped++;
    }
  }
  return PhotoPickResult(photos, skipped);
}
