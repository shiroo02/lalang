import 'package:flutter/material.dart';

import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/option_card.dart';
import '../../data/lapak_store.dart';

/// Sheet memilih salah satu lapak. Mengembalikan id, atau `null` bila ditutup.
Future<String?> showLapakPicker(
  BuildContext context, {
  required String title,
  required String currentId,
}) {
  return AppSheet.show<String>(
    context,
    AppSheet(
      title: title,
      child: Column(
        children: [
          for (final (i, l) in LapakStore.instance.items.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            OptionCard(
              title: l.name,
              subtitle: '${l.type.label} · ${l.status.label}',
              selected: l.id == currentId,
              onTap: () => Navigator.pop(context, l.id),
            ),
          ],
        ],
      ),
    ),
  );
}
