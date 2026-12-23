import '../../../core/backend/backend.dart';
import '../../../core/session/profile_store.dart';
import '../../admin/data/admin_models.dart' show InfoItem;

/// Informasi terbit dari admin (`info_items`) untuk peran pengguna saat ini;
/// tamu dianggap pelanggan. Terlama di atas, agar panduan berurutan.
class InfoRepository {
  InfoRepository._();

  static Future<List<InfoItem>> published() async {
    final mitra = ProfileStore.instance.role == 'mitra';
    final rows = await Backend.client
        .from('info_items')
        .select()
        .eq('published', true)
        .inFilter('audience', ['semua', mitra ? 'mitra' : 'pelanggan'])
        .order('created_at')
        .timeout(const Duration(seconds: 8));
    return rows.map(InfoItem.fromRow).toList();
  }
}
