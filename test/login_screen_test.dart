import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/auth/presentation/screens/login_screen.dart';
import '../lib/features/support/data/support_content.dart';

void main() {
  for (final (link, content) in [
    ('Ketentuan Layanan', '1. ${SupportContent.terms.first.title}'),
    ('Kebijakan Privasi', '1. ${SupportContent.privacy.first.title}'),
  ]) {
    testWidgets('tautan $link di layar Masuk bisa dibuka', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      expect(find.textContaining('Google'), findsNothing);
      await tester.ensureVisible(find.text(link));
      await tester.tap(find.text(link));
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget);
    });
  }
}
