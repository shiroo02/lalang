import '../../../core/backend/backend.dart';

/// Riwayat pencarian akun ini di server (khusus yang login).
class SearchHistoryRepository {
  SearchHistoryRepository._();

  /// Kata kunci terbaru di atas.
  static Future<List<String>> latest() async =>
      parse(await Backend.client.rpc('get_search_history'));

  /// Menerima daftar teks maupun baris berkolom `query`.
  static List<String> parse(Object? raw) => [
        for (final r in raw as List<dynamic>? ?? const [])
          r is Map ? r['query'] as String : r as String,
      ];

  static Future<void> record(String query) => Backend.client
      .rpc<void>('record_search', params: {'p_query': query});

  static Future<void> delete(String query) => Backend.client
      .rpc<void>('delete_search', params: {'p_query': query});
}
