import 'package:flutter/foundation.dart';

import '../../../core/backend/storage_urls.dart';
import '../../mitra/data/category_repository.dart';
import '../models/business_category.dart';

/// Kategori usaha aktif dari database (dikelola admin), dipakai Home,
/// Scan Area, Jelajahi, dan daftar kategori.
class CategoryStore extends ChangeNotifier {
  CategoryStore._();

  static final CategoryStore instance = CategoryStore._();

  List<BusinessCategory> _all = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<BusinessCategory> get all => _all;
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  /// Kategori UMKM (termasuk toko) dan jasa untuk pilihan di Scan Area.
  List<BusinessCategory> get umkmGroup =>
      [for (final c in _all) if (c.group == CategoryGroup.umkm) c];
  List<BusinessCategory> get jasaGroup =>
      [for (final c in _all) if (c.group == CategoryGroup.jasa) c];
  List<BusinessCategory> get scanCategories => _all;

  /// [dbGroup]: 'toko' | 'umkm' | 'jasa'.
  List<BusinessCategory> forHomeGroup(String dbGroup) =>
      [for (final c in _all) if (c.dbGroup == dbGroup) c];

  BusinessCategory? byId(String? id) {
    if (id == null) return null;
    for (final c in _all) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Kategori untuk sebuah lapak; jika tidak ditemukan di daftar aktif
  /// (mis. dinonaktifkan admin), dibuat dari data yang ada agar tetap tampil.
  BusinessCategory resolve({String? id, String? name, String? group}) {
    final found = byId(id);
    if (found != null) return found;
    if (name != null && name.isNotEmpty) {
      return BusinessCategory.fromDb(
        id: id ?? 'x-$name',
        name: name,
        group: group ?? 'umkm',
      );
    }
    return BusinessCategory.toko;
  }

  Future<void> load({bool force = false}) async {
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final options = await CategoryRepository.fetchActive();
      _all = [
        for (final o in options)
          BusinessCategory.fromDb(
            id: o.id,
            name: o.name,
            group: o.group,
            iconUrl: StorageUrls.categoryIcon(o.iconPath),
          ),
      ];
      _loaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
