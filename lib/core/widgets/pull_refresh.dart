import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Isi layar yang bisa ditarik ke bawah untuk memuat ulang, juga saat isinya
/// pendek. Jangan dipakai di layar berisi peta atau formulir.
class PullRefresh extends StatefulWidget {
  const PullRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.fill,
    this.loadedAt,
  });

  /// Lingkaran berhenti saat Future ini selesai.
  final Future<void> Function() onRefresh;

  /// Isi layar mulai dari hero, tanpa scroll sendiri.
  final Widget child;

  /// Mengisi sisa layar di bawah [child], mis. keadaan kosong di tengah.
  final Widget? fill;

  /// Bila diisi: saat aplikasi dibuka lagi dan data terakhir dimuat lebih dari
  /// [staleAfter] lalu (atau belum pernah), [onRefresh] dipanggil diam-diam.
  final DateTime? Function()? loadedAt;

  static const Duration staleAfter = Duration(seconds: 60);

  @override
  State<PullRefresh> createState() => _PullRefreshState();
}

class _PullRefreshState extends State<PullRefresh> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final loadedAt = widget.loadedAt;
    if (state != AppLifecycleState.resumed || loadedAt == null) return;
    final last = loadedAt();
    if (last == null ||
        DateTime.now().difference(last) > PullRefresh.staleAfter) {
      widget.onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fill = widget.fill;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColors.primary,
      backgroundColor: Colors.white,
      edgeOffset: MediaQuery.paddingOf(context).top, // di bawah status bar
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: widget.child),
          if (fill != null)
            SliverFillRemaining(hasScrollBody: false, child: fill),
        ],
      ),
    );
  }
}
