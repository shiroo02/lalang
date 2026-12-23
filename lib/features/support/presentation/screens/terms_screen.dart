import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../data/support_content.dart';
import '../widgets/sections_view.dart';

/// Ketentuan Layanan (isi: SupportContent.terms).
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          ScreenHeader(
            showBack: true,
            title: 'Ketentuan Layanan',
            subtitle: 'Lalang · Aturan memakai aplikasi',
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: SectionsView(
                updated: SupportContent.termsUpdated,
                sections: SupportContent.terms,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
