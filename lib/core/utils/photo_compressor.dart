import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

/// Memperkecil foto menjadi JPEG di bawah batas server (1 MB per berkas).
class PhotoCompressor {
  PhotoCompressor._();

  /// Sedikit di bawah 1 MB agar aman.
  static const int maxBytes = 950 * 1024;

  /// Batas keras di server (bucket Storage).
  static const int serverLimitBytes = 1024 * 1024;

  /// Melempar [FormatException] jika foto tidak bisa dibaca.
  static Future<Uint8List> toJpeg(Uint8List input) => compute(_compress, input);

  static Uint8List _compress(Uint8List input) {
    final decoded = img.decodeImage(input);
    if (decoded == null) throw const FormatException('Foto tidak bisa dibaca');

    final image = img.bakeOrientation(decoded);
    var maxSide = 1600;
    var quality = 85;
    Uint8List? best;

    for (var attempt = 0; attempt < 8; attempt++) {
      final longest = image.width > image.height ? image.width : image.height;
      final resized = longest > maxSide
          ? img.copyResize(
              image,
              width: image.width >= image.height ? maxSide : null,
              height: image.height > image.width ? maxSide : null,
            )
          : image;

      final out = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
      best = out;
      if (out.length <= maxBytes) return out;

      if (quality > 55) {
        quality -= 15;
      } else {
        maxSide = (maxSide * 0.8).round();
        quality = 70;
      }
    }
    return best!;
  }
}
