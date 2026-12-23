import 'package:flutter/material.dart';

/// Logo di kotak putih + nama aplikasi berwarna putih, untuk di atas `LalangHero`.
class LalangBrand extends StatelessWidget {
  const LalangBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white, // huruf L biru tidak terbaca langsung di hero
            borderRadius: BorderRadius.circular(12),
          ),
          // Berkas logo 1649 px memuat tulisan di bawah simbol: tampilkan hanya
          // simbolnya (jendela 800 px di sekitar titik 829, 661).
          child: Image.asset(
            'assets/images/lalang_logo.png',
            fit: BoxFit.none,
            scale: 800 / 30,
            alignment: const Alignment(0.01, -0.385),
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'Lalang',
          textScaler: TextScaler.noScaling, // bagian dari logo
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
