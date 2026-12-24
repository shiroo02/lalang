import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../mitra/presentation/widgets/choice_pill.dart';
import '../../../mitra/presentation/widgets/section_card.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';
import 'admin_export_screen.dart';
import 'admin_info_screen.dart';
import 'admin_verification_screen.dart';

/// Beranda admin: ringkasan angka, hal yang perlu ditangani, antrean
/// verifikasi, grafik tren, dan aktivitas terakhir.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, required this.onSwitchTab});

  /// 1 = Verifikasi, 3 = Moderasi.
  final ValueChanged<int> onSwitchTab;

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _statRow(List<Widget> cards) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 12),
        Expanded(child: cards[1]),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pending = store.submissionsBy(SubmissionStatus.pending);

        return AdminPage(
          title: 'Dashboard',
          pullRefresh: true,
          subtitle: 'Pantau layanan dan tugas admin',
          cardPadding: const EdgeInsets.all(12),
          card: Column(
            children: [
              _statRow([
                _StatCard(
                  icon: Icons.people_outline,
                  label: 'Total pengguna',
                  value: AdminFormat.number(store.totalUsers),
                  note:
                      '${AdminFormat.number(store.totalCustomers)} pelanggan '
                      '· ${store.totalMitra} mitra',
                ),
                _StatCard(
                  icon: Icons.storefront_outlined,
                  label: 'Mitra terdaftar',
                  value: '${store.totalMitra}',
                  note: 'Penyedia UMKM / jasa',
                ),
              ]),
              const SizedBox(height: 12),
              _statRow([
                _StatCard(
                  icon: Icons.location_on_outlined,
                  tone: AdminTone.success,
                  label: 'Total lapak',
                  value: AdminFormat.number(store.totalLapak),
                  note:
                      '${store.approvedCount} disetujui · '
                      '${store.rejectedCount} ditolak',
                ),
                _StatCard(
                  icon: Icons.pending_actions_outlined,
                  tone: AdminTone.warning,
                  label: 'Perlu verifikasi',
                  value: '${store.pendingCount}',
                  note: 'Pengajuan menunggu tinjauan',
                ),
              ]),
            ],
          ),
          children: [
            SectionCard(
              title: 'Perlu ditangani',
              child: Column(
                children: [
                  _TodoRow(
                    icon: Icons.verified_outlined,
                    tone: AdminTone.warning,
                    count: store.pendingCount,
                    label: 'Verifikasi lapak baru',
                    action: 'Periksa ›',
                    onTap: () => onSwitchTab(1),
                  ),
                  const SizedBox(height: 10),
                  _TodoRow(
                    icon: Icons.flag_outlined,
                    tone: AdminTone.danger,
                    count: store.openCount(),
                    label: 'Laporan konten',
                    action: 'Tinjau ›',
                    onTap: () => onSwitchTab(3),
                  ),
                  const SizedBox(height: 10),
                  _TodoRow(
                    icon: Icons.article_outlined,
                    tone: AdminTone.info,
                    count: store.draftCount,
                    label: 'Draf informasi aplikasi',
                    action: 'Kelola ›',
                    onTap: () => _open(context, const AdminInfoScreen()),
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Antrean verifikasi',
              subtitle:
                  '${pending.length.clamp(0, 3)} pengajuan terbaru dari '
                  '${store.pendingCount} yang menunggu.',
              action: 'Lihat ${store.pendingCount} antrean ›',
              onAction: () => onSwitchTab(1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (pending.isEmpty)
                    const AdminNote('Tidak ada pengajuan yang menunggu.'),
                  for (final (i, s) in pending.take(3).indexed) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.border),
                    InkWell(
                      onTap: () =>
                          _open(context, SubmissionDetailScreen(submission: s)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: AdminTitleRow(
                          title: s.name,
                          subtitle:
                              '${s.detailLine}\n'
                              '${AdminFormat.short(s.submittedAt)}',
                          chip: ToneChip.submission(s.status),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const _TrendCard(),
            SectionCard(
              title: 'Ekspor & rekap data',
              subtitle:
                  'Unduh rekap pengajuan, tren mingguan, laporan, dan '
                  'data penting lain sebagai PDF atau Excel.',
              child: PrimaryButton(
                label: 'Ekspor data',
                leadingIcon: Icons.download_outlined,
                onPressed: () => _open(context, const AdminExportScreen()),
              ),
            ),
            SectionCard(
              title: 'Aktivitas terakhir',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (store.activity.isEmpty)
                    const AdminNote('Belum ada aktivitas.'),
                  for (final a in store.activity.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '${AdminFormat.short(a.time)} · ${a.text}',
                        style: const TextStyle(
                          fontSize: AppText.body,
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
    required this.icon,
    this.tone = AdminTone.info,
    required this.label,
    required this.value,
    required this.note,
  });

  final IconData icon;
  final AdminTone tone;
  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: AdminNote(label)),
              CircleAvatar(
                radius: 16,
                backgroundColor: tone.background,
                child: Icon(icon, size: 18, color: tone.foreground),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: AppText.display,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            style: const TextStyle(
              fontSize: AppText.caption,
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
    required this.icon,
    required this.tone,
    required this.count,
    required this.label,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final AdminTone tone;
  final int count;
  final String label;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: tone.background,
                child: Icon(icon, size: 18, color: tone.foreground),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ToneChip('$count', tone),
              const SizedBox(width: 8),
              Text(
                action,
                style: const TextStyle(
                  fontSize: AppText.body,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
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

  Future<void> _openHistory() async {
    final store = AdminStore.instance;
    final picked = await AppSheet.show<int>(
      context,
      AppSheet(
        title: 'Riwayat ${_metric.label.toLowerCase()}',
        subtitle:
            '${AdminStore.historyWeeks} minggu terakhir · ketuk minggu '
            'untuk melihat grafiknya',
        child: Column(
          children: [
            for (var i = 0; i < AdminStore.historyWeeks; i++)
              _HistoryRow(
                range: AdminFormat.weekRange(store.weekStart(i)),
                label: _weekLabel(i),
                total: store.weekTotal(_metric, i),
                delta: _delta(store, i),
                deltaColor: _deltaColor,
                selected: i == _offset,
                index: i,
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _offset = picked);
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

        return SectionCard(
          title: _metric.label,
          subtitle:
              '$total ${_metric.unit} · '
              '${AdminFormat.weekRange(store.weekStart(_offset))}',
          action: 'Riwayat ›',
          onAction: _openHistory,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final m in _order)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoicePill(
                          label: m.chip,
                          selected: m == _metric,
                          onTap: () => setState(() => _metric = m),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: const ShapeDecoration(
                  color: AppColors.fieldFill,
                  shape: StadiumBorder(
                    side: BorderSide(color: AppColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Minggu sebelumnya',
                      onPressed: _offset >= AdminStore.historyWeeks - 1
                          ? null
                          : () => setState(() => _offset++),
                      icon: const Icon(Icons.chevron_left),
                      color: AppColors.navy,
                    ),
                    Expanded(
                      child: Text(
                        _weekLabel(_offset),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Minggu berikutnya',
                      onPressed: _offset == 0
                          ? null
                          : () => setState(() => _offset--),
                      icon: const Icon(Icons.chevron_right),
                      color: AppColors.navy,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                          fontSize: AppText.caption,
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

/// Satu minggu di riwayat; diketuk → sheet tertutup dengan nomor minggunya.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.index,
    required this.range,
    required this.label,
    required this.total,
    required this.delta,
    required this.deltaColor,
    required this.selected,
  });

  final int index;
  final String range;
  final String label;
  final int total;
  final int? delta;
  final Color Function(int) deltaColor;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final pct = delta;
    return Material(
      color: selected ? AppColors.primaryLight : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pop(context, index),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      range,
                      style: const TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    AdminNote(label),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      fontSize: AppText.section,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  if (pct != null)
                    Text(
                      '${pct > 0 ? '+' : ''}$pct%',
                      style: TextStyle(
                        fontSize: AppText.caption,
                        fontWeight: FontWeight.w700,
                        color: deltaColor(pct),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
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
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 26,
                  height: values[i] == 0 ? 3 : chartHeight * values[i] / max,
                  decoration: BoxDecoration(
                    color: i == highlight
                        ? AppColors.primary
                        : const Color(0xFFBFD7FF),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(13),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AdminFormat.dayNames[i],
                  style: const TextStyle(
                    fontSize: AppText.caption,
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
