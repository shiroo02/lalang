import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_defaults.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'circle_icon_button.dart';
import 'lalang_brand.dart';

/// Hero biru bertepi gelombang di puncak layar (termasuk area status bar).
/// [title] otomatis putih tebal. [height] adalah tinggi minimum: hero memanjang
/// bila teks diperbesar pengguna.
class LalangHero extends StatefulWidget {
  const LalangHero({
    super.key,
    required this.title,
    this.subtitle,
    this.height,
    this.showBack = false,
    this.leading,
    this.trailing,
    this.showMap = false,
    this.animate = true,
  });

  final Widget title;
  final String? subtitle;

  /// Null (standar): header ringkas satu baris. Diisi: hero besar dengan
  /// tinggi minimum ini (Beranda dan layar masuk).
  final double? height;
  final bool showBack;

  /// Pengganti tombol kembali di kiri atas.
  final Widget? leading;

  /// Pengganti logo Lalang di kanan atas. Header ringkas dengan tombol
  /// kembali tidak menampilkan logo.
  final Widget? trailing;

  /// Peta hias dengan pin, chip usaha, dan chip lokasi (hero besar).
  final bool showMap;

  /// Gerak halus pada peta hias. Tetap mati bila pengguna mematikan animasi di
  /// perangkatnya, dan tidak berpengaruh tanpa [showMap].
  final bool animate;

  @override
  State<LalangHero> createState() => _LalangHeroState();
}

class _LalangHeroState extends State<LalangHero>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));

  void _syncAnimation() {
    final run = widget.animate &&
        widget.showMap &&
        !MediaQuery.disableAnimationsOf(context);
    if (run && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!run) {
      _controller.value = 0; // sekaligus menghentikan
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(LalangHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LalangHero(:title, :subtitle, :height, :showBack, :showMap) = widget;
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipPath(
        clipper: const _WaveClipper(),
        child: CustomPaint(
          painter: _HeroPainter(road: !showMap),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (height ?? 0) + top),
            child: height == null
                ? _compact(top)
                : Padding(
              // Bawah: ruang gelombang + bagian yang ditimpa ElevatedFormCard.
              padding: EdgeInsets.only(top: top + 16, bottom: 56),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (widget.leading != null) ...[
                          Flexible(child: widget.leading!),
                          const SizedBox(width: 12),
                        ] else if (showBack)
                          CircleIconButton.back(context),
                        widget.trailing ?? const LalangBrand(),
                        if (showMap) ...[
                          const SizedBox(width: 12),
                          const Flexible(child: HeroChip(AppDefaults.fallbackPlace)),
                        ],
                      ],
                    ),
                  ),
                  if (showMap)
                    ExcludeSemantics(
                      child: RepaintBoundary(child: _HeroMap(_controller)),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle.merge(
                          style: TextStyle(
                            fontSize: showMap ? AppText.display : AppText.title,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          child: title,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: AppText.body,
                              height: 1.4,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Tombol kembali, judul, dan satu baris keterangan sejajar (~100 dp).
  Widget _compact(double top) {
    final LalangHero(:title, :subtitle, :showBack) = widget;
    final leading =
        widget.leading ?? (showBack ? CircleIconButton.back(context) : null);
    final trailing = widget.trailing ?? (showBack ? null : const LalangBrand());

    return Padding(
      // Bawah: 24 ditimpa ElevatedFormCard, sisanya ruang gelombang.
      padding: EdgeInsets.fromLTRB(20, top + 12, 20, 40),
      child: Row(
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 12)],
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle.merge(
                    style: const TextStyle(
                      fontSize: AppText.header,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                    child: title,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppText.body,
                        height: 1.4,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing],
        ],
      ),
    );
  }
}

/// Chip transparan di atas hero biru (nama tempat, jumlah lapak).
class HeroChip extends StatelessWidget {
  const HeroChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
        ),
      ),
      child: Text(
        label, // turun baris bila sempit, tidak dipotong
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: AppText.caption, color: Colors.white),
      ),
    );
  }
}

/// Peta hias: blok, jalan putus-putus, pin, dan chip usaha.
class _HeroMap extends StatelessWidget {
  const _HeroMap(this.animation);

  final Animation<double> animation;

  /// Melayang naik-turun [distance] px; [phase] 0–1 membedakan iramanya.
  Widget _float(double phase, double distance, Widget child) => AnimatedBuilder(
        animation: animation,
        builder: (_, child) => Transform.translate(
          offset: Offset(
            0,
            distance * math.sin(2 * math.pi * (animation.value + phase)),
          ),
          child: child,
        ),
        child: child,
      );

  Widget _pin(double x, double y, Color color, double size, double phase) =>
      Align(
        alignment: Alignment(x, y),
        child: _float(
          phase,
          4,
          CircleAvatar(
            radius: size * 0.75,
            backgroundColor: color.withValues(alpha: 0.25),
            child: Icon(Icons.location_on, color: color, size: size),
          ),
        ),
      );

  Widget _chip(double x, double y, double angle, IconData icon,
          Color color, String label, double phase) =>
      Align(
        alignment: Alignment(x, y),
        child: _float(
          phase,
          3,
          Transform.rotate(
            angle: angle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: ShapeDecoration(
                color: Colors.white,
                shape: const StadiumBorder(),
                shadows: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    // Hiasan: ukurannya tidak ikut membesar agar peta tetap muat.
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: AppText.caption,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: CustomPaint(
        painter: _MapPainter(animation),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Stack(
            children: [
              _pin(-0.65, 0.75, AppColors.accentOrange, 24, 0),
              _pin(0.1, -0.7, Colors.white, 16, 0.35),
              _pin(0.62, 0.42, Colors.white, 20, 0.7),
              _chip(-1, -0.6, -0.05, Icons.storefront_outlined,
                  AppColors.primary, 'Warung', 0.5),
              _chip(0.95, -0.75, 0.04, Icons.build_outlined,
                  AppColors.accentOrange, 'Bengkel', 0.15),
              _chip(-0.12, 0.85, -0.02, Icons.handyman_outlined,
                  AppColors.primary, 'Jasa', 0.8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Jalan melengkung melintasi [size] pada ketinggian relatif [y].
Path _roadPath(Size size, double y) {
  final w = size.width, h = size.height;
  return Path()
    ..moveTo(0, h * (y + 0.15))
    ..cubicTo(w * 0.3, h * (y - 0.15), w * 0.45, h * (y + 0.3), w * 0.7, h * y)
    ..quadraticBezierTo(w * 0.85, h * (y - 0.15), w, h * (y - 0.2));
}

Paint _stroke(double alpha, double width) => Paint()
  ..color = Colors.white.withValues(alpha: alpha)
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

class _HeroPainter extends CustomPainter {
  const _HeroPainter({required this.road});

  final bool road;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(size.width, 0),
      size.width * 0.35,
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
    if (road) canvas.drawPath(_roadPath(size, 0.55), _stroke(0.1, 10));
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.road != road;
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final block = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (final (x, y, w, h) in [
      (0.06, 0.28, 0.2, 0.34),
      (0.3, 0.12, 0.24, 0.4),
      (0.58, 0.4, 0.22, 0.34),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * x, size.height * y, size.width * w,
              size.height * h),
          const Radius.circular(14),
        ),
        block,
      );
    }

    final road = _roadPath(size, 0.72);
    canvas.drawPath(road, _stroke(0.25, 12));
    final dash = _stroke(0.6, 2);
    for (final metric in road.computeMetrics()) {
      // 5 langkah garis (5 × 14 px) per putaran, jadi sambungannya mulus.
      for (var d = animation.value * 70 % 14 - 14; d < metric.length; d += 14) {
        if (d + 8 <= 0) continue;
        canvas.drawPath(metric.extractPath(math.max(0, d), d + 8), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.animation != animation;
}

class _WaveClipper extends CustomClipper<Path> {
  const _WaveClipper();

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    return Path()
      ..lineTo(0, h - 8)
      ..cubicTo(w * 0.2, h - 16, w * 0.3, h + 4, w * 0.5, h - 6)
      ..cubicTo(w * 0.7, h - 18, w * 0.8, h, w, h - 12)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(_WaveClipper old) => false;
}
