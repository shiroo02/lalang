import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Peta di atas dengan panel putih yang bisa ditarik ke atas (Jelajahi, Hasil
/// Scan, Rute).
class MapSheetView extends StatelessWidget {
  const MapSheetView({
    super.key,
    required this.map,
    required this.sheetFraction,
    required this.children,
    this.top,
  });

  /// Bagian bawah peta yang tertutup panel; berikan ke `UmkmMap.bottomInset`
  /// agar atribusi peta tetap terlihat.
  static const double overlap = 28;

  final Widget map;
  final double sheetFraction;
  final List<Widget> children;

  /// Kontrol yang melayang di atas peta.
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return LayoutBuilder(
      builder: (context, c) => Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: c.maxHeight * (1 - sheetFraction) + overlap,
            child: map,
          ),
          if (top != null) Positioned(top: 0, left: 0, right: 0, child: top!),
          DraggableScrollableSheet(
            initialChildSize: sheetFraction,
            minChildSize: sheetFraction,
            maxChildSize: 0.95,
            builder: (context, controller) => Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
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
                  ...children,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
