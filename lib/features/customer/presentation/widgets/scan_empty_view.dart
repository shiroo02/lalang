import 'package:flutter/material.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';

/// Tampilan "Yah, belum ada lapak di dekat sini." (hasil scan kosong).
class ScanEmptyView extends StatelessWidget {
  const ScanEmptyView({super.key, required this.onEnlargeRadius});

  final VoidCallback onEnlargeRadius;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.radar,
          title: 'Yah, belum ada lapak di dekat sini.',
          message: 'Tidak ada UMKM atau jasa yang ditemukan dalam radius ini. '
              'Coba perbesar jangkauan radius scan kamu.',
          actions: [
            PrimaryButton(
              label: 'Perbesar Radius Scan',
              onPressed: onEnlargeRadius,
            ),
          ],
        ),
      ),
    );
  }
}
