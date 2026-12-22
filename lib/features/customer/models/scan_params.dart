import '../../../core/utils/formatters.dart';
import 'business_category.dart';

class ScanParams {
  const ScanParams({
    required this.radiusMeters,
    required this.categories,
    required this.userLat,
    required this.userLon,
  });

  final int radiusMeters;
  final List<BusinessCategory> categories;
  final double userLat;
  final double userLon;

  String get radiusLabel => Formatters.meters(radiusMeters);

  String get summary =>
      'Radius $radiusLabel · ${categories.length} jenis dipilih';
}