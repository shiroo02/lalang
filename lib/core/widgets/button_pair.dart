import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../utils/text_width.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

/// Dua tombol berdampingan; bertumpuk bila salah satu teksnya tidak muat.
/// Saat bertumpuk, tombol utama selalu di atas.
///
/// Memakai `LayoutBuilder`: di dalam `AlertDialog`, bungkus isinya dengan
/// `SizedBox(width: double.maxFinite)`.
class ButtonPair extends StatelessWidget {
  const ButtonPair({
    super.key,
    required this.labels,
    required this.first,
    required this.second,
  });

  /// Teks kedua tombol, untuk mengukur lebarnya.
  final List<String> labels;
  final Widget first;
  final Widget second;

  static const double _gap = 12;

  /// Jarak tepi tombol ditambah ikon (28) bila ada.
  static double _chrome(Widget button) => switch (button) {
    PrimaryButton(leadingIcon: null) ||
    SecondaryButton(leadingIcon: null) => 28,
    _ => 56,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final half = (c.maxWidth - _gap) / 2;
        final style = Theme.of(context).textTheme.labelLarge!.copyWith(
          fontSize: AppText.button,
          fontWeight: FontWeight.w600,
        );
        bool fits(String label, Widget button) =>
            textWidth(context, label, style) + _chrome(button) <= half;
        if (fits(labels.first, first) && fits(labels.last, second)) {
          return Row(
            children: [
              Expanded(child: first),
              const SizedBox(width: _gap),
              Expanded(child: second),
            ],
          );
        }
        final stacked = [first, const SizedBox(height: 10), second];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: second is PrimaryButton
              ? stacked.reversed.toList()
              : stacked,
        );
      },
    );
  }
}
