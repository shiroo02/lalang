import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Isi `Scaffold` yang diawali `LalangHero` dan bisa digulir. Hero mengisi area
/// status bar; begitu digulir, area itu ditutup biru agar isi tidak menimpa
/// jam dan ikon HP.
class HeroBody extends StatefulWidget {
  const HeroBody({super.key, required this.child});

  final Widget child;

  @override
  State<HeroBody> createState() => _HeroBodyState();
}

class _HeroBodyState extends State<HeroBody> {
  bool _scrolled = false;

  bool _onScroll(ScrollNotification n) {
    // depth 0 = halaman, bukan daftar mendatar atau isian di dalamnya.
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      final scrolled = n.metrics.pixels > 0;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: SafeArea(top: false, child: widget.child),
        ),
        if (_scrolled)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: const AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: ColoredBox(color: AppColors.primary),
            ),
          ),
      ],
    );
  }
}
