import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';
import 'admin_export_screen.dart';

/// Beranda admin: ringkasan angka, hal yang perlu ditangani, grafik
/// persetujuan, antrean verifikasi, dan aktivitas terakhir.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, required this.onSwitchTab});

  /// 1 = Verifikasi, 3 = Moderasi, 4 = Lainnya.
  final ValueChanged<int> onSwitchTab;

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pending = store.submissionsBy(SubmissionStatus.pending);

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const AdminPageHeader(
              title: 'Dashboard',
              subtitle: 'Pantau layanan dan pekerjaan admin yang perlu ditangani.',
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Total pengguna',
                    value: AdminFormat.number(store.totalUsers),
                    note:
                        '${AdminFormat.number(store.totalCustomers)} pelanggan · ${store.totalMitra} mitra',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Mitra terdaftar',
                    value: '${store.totalMitra}',
                    note: 'Penyedia UMKM / jasa',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Total lapak',
                    value: AdminFormat.number(store.totalLapak),
                    note:
                        '${store.approvedCount} disetujui · ${store.rejectedCount} ditolak',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Perlu verifikasi',
                    value: '${store.pendingCount}',
                    valueColor: AppColors.primary,
                    note: 'Pengajuan menunggu tinjauan',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ---- Perlu ditangani ----
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AdminSectionHeader(title: 'Perlu ditangani'),
                  const SizedBox(height: 14),
                  _TodoRow(
                    count: store.pendingCount,
                    label: 'Verifikasi lapak baru',
                    action: 'Periksa ›',
                    onTap: () => onSwitchTab(1),
                  ),
                  _TodoRow(
                    count: store.openCount(),
                    label: 'Laporan konten',
                    action: 'Tinjau ›',
                    onTap: () => onSwitchTab(3),
                  ),
                  _TodoRow(
                    count: store.draftCount,
                    label: 'Draf informasi aplikasi',
                    action: 'Kelola ›',
                    onTap: () => onSwitchTab(4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- Tren mingguan (dengan riwayat) ----
            const _TrendCard(),
            const SizedBox(height: 16),

            // ---- Antrean verifikasi ----
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminSectionHeader(
                    title: 'Antrean verifikasi',
                    action: 'Lihat ${store.pendingCount} antrean ›',
                    onAction: () => onSwitchTab(1),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${pending.length.clamp(0, 3)} pengajuan terbaru dari '
                    '${store.pendingCount} yang menunggu.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (pending.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Tidak ada pengajuan yang menunggu.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final s in pending.take(3))
                      _QueueRow(
                        submission: s,
                        onReview: () {
                          store.focusSubmission(s.id);
                          onSwitchTab(1);
                        },
                      ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- Ekspor ----
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AdminSectionHeader(title: 'Ekspor & rekap data'),
                  const SizedBox(height: 6),
                  const Text(
                    'Unduh rekap pengajuan, tren mingguan, laporan, dan data '
                    'penting lain sebagai PDF atau Excel.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Ekspor data',
                    leadingIcon: Icons.download_outlined,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminExportScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- Aktivitas terakhir ----
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AdminSectionHeader(title: 'Aktivitas terakhir'),
                  const SizedBox(height: 14),
                  if (store.activity.isEmpty)
                    const Text(
                      'Belum ada aktivitas.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  for (final a in store.activity.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '${AdminFormat.short(a.time)} · ${a.text}',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.note,
    this.valueColor = AppColors.navy,
  });

  final String label;
  final String value;
  final String note;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            note,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodoRow extends StatelessWidget {
  const _TodoRow({
    required this.count,
    required this.label,
    required this.action,
    required this.onTap,
  });

  final int count;
  final String label;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.navy,
                ),
              ),
            ),
            Text(
              action,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendCard extends StatefulWidget {
  const _TrendCard();

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  static const List<TrendMetric> _order = [
    TrendMetric.approved,
    TrendMetric.submitted,
    TrendMetric.rejected,
    TrendMetric.newUsers,
    TrendMetric.reports,
  ];

  TrendMetric _metric = TrendMetric.approved;
  int _offset = 0; // 0 = minggu ini

  int _peak(List<int> values) {
    var best = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[best]) best = i;
    }
    return best;
  }

  String _weekLabel(int offset) =>
      offset == 0 ? 'Minggu ini' : '$offset minggu lalu';

  /// Persentase perubahan dibanding minggu sebelumnya (null jika tak ada).
  int? _delta(AdminStore store, int offset) {
    if (offset + 1 >= AdminStore.historyWeeks) return null;
    final prev = store.weekTotal(_metric, offset + 1);
    if (prev == 0) return null;
    final now = store.weekTotal(_metric, offset);
    return ((now - prev) / prev * 100).round();
  }

  Color _deltaColor(int pct) {
    if (pct == 0) return AppColors.textSecondary;
    final good = (pct > 0) == _metric.goodWhenUp;
    return good ? AppColors.success : AppColors.error;
  }

  void _openHistory() {
    final store = AdminStore.instance;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Riwayat ${_metric.label.toLowerCase()}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${AdminStore.historyWeeks} minggu terakhir · ketuk minggu untuk melihat grafiknya',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: AdminStore.historyWeeks,
                  itemBuilder: (_, i) {
                    final total = store.weekTotal(_metric, i);
                    final pct = _delta(store, i);
                    return InkWell(
                      onTap: () {
                        setState(() => _offset = i);
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: i == _offset
                              ? AppColors.primaryLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AdminFormat.weekRange(store.weekStart(i)),
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  Text(
                                    _weekLabel(i),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$total',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                                if (pct != null)
                                  Text(
                                    '${pct > 0 ? '+' : ''}$pct%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _deltaColor(pct),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final values = store.weekValues(_metric, _offset);
        final total = values.fold<int>(0, (sum, v) => sum + v);
        final pct = _delta(store, _offset);
        final highlight = _offset == 0 ? store.todayIndex : _peak(values);

        return AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminSectionHeader(
                title: _metric.label,
                action: 'Riwayat ›',
                onAction: _openHistory,
              ),
              const SizedBox(height: 6),
              Text(
                '$total ${_metric.unit} · '
                '${AdminFormat.weekRange(store.weekStart(_offset))}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final m in _order) ...[
                      GestureDetector(
                        onTap: () => setState(() => _metric = m),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: m == _metric
                                ? AppColors.primary
                                : AppColors.fieldFill,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            m.chip,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: m == _metric
                                  ? Colors.white
                                  : AppColors.navy,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Minggu sebelumnya',
                    onPressed: _offset >= AdminStore.historyWeeks - 1
                        ? null
                        : () => setState(() => _offset++),
                    icon: const Icon(Icons.chevron_left),
                    color: AppColors.primary,
                  ),
                  Expanded(
                    child: Text(
                      _weekLabel(_offset),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Minggu berikutnya',
                    onPressed:
                        _offset == 0 ? null : () => setState(() => _offset--),
                    icon: const Icon(Icons.chevron_right),
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _WeeklyBars(values: values, highlight: highlight),
              if (pct != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      pct == 0
                          ? Icons.trending_flat
                          : (pct > 0 ? Icons.trending_up : Icons.trending_down),
                      size: 18,
                      color: _deltaColor(pct),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${pct > 0 ? '+' : ''}$pct% dibanding minggu sebelumnya',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _deltaColor(pct),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({required this.values, required this.highlight});

  final List<int> values;
  final int highlight;

  @override
  Widget build(BuildContext context) {
    var max = 1;
    for (final v in values) {
      if (v > max) max = v;
    }
    const chartHeight = 110.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${values[i]}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 30,
                  height: values[i] == 0 ? 3 : chartHeight * values[i] / max,
                  decoration: BoxDecoration(
                    color: i == highlight
                        ? AppColors.primary
                        : const Color(0xFFBFD7FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AdminFormat.dayNames[i],
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.submission, required this.onReview});

  final LapakSubmission submission;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            submission.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            submission.detailLine,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  AdminFormat.short(submission.submittedAt),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const StatusPill(
                text: 'Menunggu',
                color: AppColors.warning,
                background: AppColors.warningLight,
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: TextButton(
                  onPressed: onReview,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Tinjau'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
