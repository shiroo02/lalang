import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../support/presentation/screens/privacy_policy_screen.dart';
import '../../../support/presentation/screens/terms_screen.dart';

/// Potongan teks "Ketentuan Layanan dan Kebijakan Privasi" yang tertaut.
List<InlineSpan> legalLinks(BuildContext context, {double fontSize = AppText.caption}) => [
      _link(context, 'Ketentuan Layanan', const TermsScreen(), fontSize),
      const TextSpan(text: ' dan '),
      _link(context, 'Kebijakan Privasi', const PrivacyPolicyScreen(), fontSize),
    ];

InlineSpan _link(
  BuildContext context,
  String text,
  Widget screen,
  double fontSize,
) =>
    WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => screen),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            height: 1.6,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
