import 'package:latlong2/latlong.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';

/// Store berisi data kecil untuk tes ekspor dan layar admin.
/// Rabu, 23 Desember 2026; nilai tren = nomor urut hari (0–83).
AdminStore fixtureStore() {
  final t = DateTime(2026, 12, 20, 9);
  LapakSubmission lapak(String id, SubmissionStatus status) => LapakSubmission(
        id: id,
        code: 'LP-000$id',
        ownerId: 'u1',
        name: 'Warung Nasi Kuning Ibu Hajah $id',
        ownerName: 'Rina Wati',
        categoryLabel: 'Warung Makan',
        typeLabel: 'UMKM',
        isRoaming: false,
        whatsapp: '081299998888',
        address: 'Jalan Rahasia No. 1',
        point: const LatLng(-2.85, 118.8),
        submittedAt: t,
        status: status,
        note: status == SubmissionStatus.rejected ? 'Hubungi 0812-9999-8888' : null,
        decidedAt: status == SubmissionStatus.pending ? null : t,
      );

  return AdminStore(
    today: DateTime.utc(2026, 12, 23),
    loaded: true,
    submissions: [
      lapak('1', SubmissionStatus.pending),
      lapak('2', SubmissionStatus.approved),
      lapak('3', SubmissionStatus.rejected),
    ],
    reports: [
      ContentReport(
        id: 'r1',
        code: 'RP-001',
        kind: ReportKind.news,
        targetName: 'Warung Nasi Kuning',
        reasonTitle: 'Spam atau iklan',
        reasonQuote: 'Berulang',
        reportedAt: t,
        contentTitle: 'Promo',
        contentBody: 'isi',
        publishedAt: t,
      ),
    ],
    users: const [
      AdminUser(
        id: 'u1',
        name: 'Rina Wati',
        email: 'rina@contoh.id',
        kind: AccountKind.mitra,
      ),
      AdminUser(
        id: 'u2',
        name: 'Fajar',
        email: 'fajar@contoh.id',
        kind: AccountKind.customer,
        restricted: true,
        restrictionReason: 'spam dari +62 812 9999 8888',
      ),
    ],
    infos: const [
      InfoItem(
        id: 'i1',
        title: 'Panduan Menjadi Mitra',
        type: 'Panduan',
        audience: 'Mitra',
        body: 'isi',
      ),
    ],
    categories: const [
      CategoryItem(id: 'c1', name: 'Servis Elektronik', group: 'Jasa'),
      CategoryItem(id: 'c2', name: 'Kopi', group: 'UMKM', active: false),
    ],
    activity: [ActivityEntry(t, 'Akun dihapus. Alasan: 081299998888')],
    stats: const {
      'customers': 1200,
      'mitra': 34,
      'restricted': 1,
      'lapak_total': 3,
      'lapak_approved': 1,
      'lapak_rejected': 1,
      'lapak_pending': 1,
      'reports_open': 1,
      'reports_open_news': 1,
      'reports_open_review': 0,
      'info_draft': 1,
      'info_published': 0,
      'categories_active': 1,
    },
    trends: {
      for (final m in TrendMetric.values) m: List.generate(84, (i) => i),
    },
  );
}
