import 'package:flutter/material.dart';

import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../data/support_content.dart';
import '../widgets/sections_view.dart';

/// Ketentuan Layanan (isi: SupportContent.terms).
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          child: Column(
            children: [
              LalangHero(
                height: 0,
                showBack: true,
                title: Text('Ketentuan Layanan'),
                subtitle: 'Lalang · Aturan memakai aplikasi',
              ),
              ElevatedFormCard(
                child: SectionsView(
                  updated: SupportContent.termsUpdated,
                  sections: SupportContent.terms,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
