import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../news/models/lapak_news.dart';

enum NotificationKind { lapakNews, reviewPosted, newNearby, welcome }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.umkmId,
    this.newsId,
    this.thumbPath,
    this.unread = false,
  });

  /// Baris tabel `notifications` (server hanya mengirim jenis kabar).
  factory AppNotification.fromNewsRow(Map<String, dynamic> r) {
    final photos = LapakNews.pathsFrom((r['news'] as Map?)?['photos']);
    return AppNotification(
      id: r['id'] as String,
      kind: NotificationKind.lapakNews,
      title: r['title'] as String,
      body: r['body'] as String,
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      umkmId: r['lapak_id'] as String?,
      newsId: r['news_id'] as String?,
      thumbPath: photos.isEmpty ? null : photos.first,
      unread: !(r['read'] as bool),
    );
  }

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;

  /// Usaha terkait (untuk kabar, ulasan & lapak baru).
  final String? umkmId;

  /// Kabar terkait (khusus [NotificationKind.lapakNews]).
  final String? newsId;

  /// Path foto kecil di Storage (khusus kabar lapak).
  final String? thumbPath;
  final bool unread;

  IconData get icon {
    switch (kind) {
      case NotificationKind.lapakNews:
        return Icons.campaign_outlined;
      case NotificationKind.reviewPosted:
        return Icons.star_border;
      case NotificationKind.newNearby:
        return Icons.map_outlined;
      case NotificationKind.welcome:
        return Icons.headset_mic_outlined;
    }
  }

  /// Notifikasi yang bisa dibuka (punya layar tujuan).
  bool get isTappable => kind != NotificationKind.welcome;

  String get timeLabel => Formatters.timeAgo(createdAt);

  AppNotification copyWith({bool? unread}) {
    return AppNotification(
      id: id,
      kind: kind,
      title: title,
      body: body,
      createdAt: createdAt,
      umkmId: umkmId,
      newsId: newsId,
      thumbPath: thumbPath,
      unread: unread ?? this.unread,
    );
  }
}
