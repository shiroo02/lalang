import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';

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
    this.thumbAsset,
    this.thumbBytes,
    this.unread = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;

  /// Usaha terkait (untuk kabar, ulasan & lapak baru).
  final String? umkmId;

  /// Kabar terkait (khusus [NotificationKind.lapakNews]).
  final String? newsId;

  /// Foto kecil (khusus kabar lapak).
  final String? thumbAsset;
  final Uint8List? thumbBytes;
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
      thumbAsset: thumbAsset,
      thumbBytes: thumbBytes,
      unread: unread ?? this.unread,
    );
  }
}
