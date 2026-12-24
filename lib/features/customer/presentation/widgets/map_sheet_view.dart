import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';

/// Peta di atas dengan panel putih yang bisa ditarik ke atas (Jelajahi, Hasil
/// Scan, Rute).
class MapSheetView extends StatefulWidget {
  const MapSheetView({
    super.key,
    required this.map,
    required this.sheetFraction,
    required this.children,
    this.top,
    this.focusKey,
  });

  /// Bagian bawah peta yang tertutup panel; berikan ke `UmkmMap.bottomInset`
  /// agar atribusi peta tetap terlihat.
  static const double overlap = 28;

  final Widget map;

  /// Tinggi awal (dan terkecil) panel terhadap tinggi area ini.
  final double sheetFraction;
  final List<Widget> children;

  /// Kontrol yang melayang di atas peta.
  final Widget? top;

  /// Pin yang dipilih. Saat berganti, panel naik ke [focusFraction] agar kartu
  /// lapaknya terlihat; null mengembalikan panel ke [sheetFraction].
  final Object? focusKey;

  static const double focusFraction = 0.46;

  /// Menggeser peta agar [point] berada di tengah bagian yang tidak tertutup
  /// panel saat pin dipilih. [topInset] = kontrol yang melayang di atas peta.
  static void showPin(
    MapController map,
    LatLng point, {
    required double sheetFraction,
    double topInset = 0,
  }) {
    final mapHeight = map.camera.nonRotatedSize.height;
    final height = (mapHeight - overlap) / (1 - sheetFraction);
    final y = (topInset + height * (1 - focusFraction)) / 2;
    map.move(point, map.camera.zoom, offset: Offset(0, y - mapHeight / 2));
  }

  @override
  State<MapSheetView> createState() => _MapSheetViewState();
}

class _MapSheetViewState extends State<MapSheetView> {
  final _sheet = DraggableScrollableController();
  ScrollController? _list;

  @override
  void didUpdateWidget(MapSheetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusKey == widget.focusKey) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sheet.isAttached) return;
      if (_list?.hasClients ?? false) _list!.jumpTo(0);
      _sheet.animateTo(
        widget.focusKey == null
            ? widget.sheetFraction
            : MapSheetView.focusFraction,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MapSheetView(:map, :sheetFraction, :children, :top) = widget;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return LayoutBuilder(
      builder: (context, c) => Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: c.maxHeight * (1 - sheetFraction) + MapSheetView.overlap,
            child: map,
          ),
          if (top != null) Positioned(top: 0, left: 0, right: 0, child: top),
          DraggableScrollableSheet(
            controller: _sheet,
            initialChildSize: sheetFraction,
            minChildSize: sheetFraction,
            maxChildSize: 0.95,
            builder: (context, controller) {
              _list = controller;
              return Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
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
              );
            },
          ),
        ],
      ),
    );
  }
}
