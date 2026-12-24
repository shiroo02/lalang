import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Isi layar yang bisa ditarik ke bawah untuk memuat ulang, juga saat isinya
/// pendek. Jangan dipakai di layar berisi peta atau formulir.
class PullRefresh extends StatelessWidget {
  const PullRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.fill,
  });

  /// Lingkaran berhenti saat Future ini selesai.
  final Future<void> Function() onRefresh;

  /// Isi layar mulai dari hero, tanpa scroll sendiri.
  final Widget child;

  /// Mengisi sisa layar di bawah [child], mis. keadaan kosong di tengah.
  final Widget? fill;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      backgroundColor: Colors.white,
      edgeOffset: MediaQuery.paddingOf(context).top, // di bawah status bar
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: child),
          if (fill != null)
            SliverFillRemaining(hasScrollBody: false, child: fill),
        ],
      ),
    );
  }
}
