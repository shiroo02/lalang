import '../../../core/backend/backend.dart';

class CategoryOption {
  const CategoryOption({
    required this.id,
    required this.name,
    required this.group,
  });

  final String id;
  final String name;

  /// 'toko' | 'umkm' | 'jasa'
  final String group;
}

/// Kategori usaha yang dikelola admin (tabel `categories`).
class CategoryRepository {
  CategoryRepository._();

  static Future<List<CategoryOption>> fetchActive() async {
    final rows = await Backend.client
        .from('categories')
        .select('id, name, grp')
        .eq('active', true)
        .order('sort_order')
        .order('name');
    return [
      for (final r in rows)
        CategoryOption(
          id: r['id'] as String,
          name: r['name'] as String,
          group: r['grp'] as String,
        ),
    ];
  }
}
