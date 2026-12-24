import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import 'legal_link.dart';

/// Centang persetujuan wajib di form daftar. Ikut `Form.validate()`.
class TermsConsentField extends StatelessWidget {
  const TermsConsentField({super.key});

  @override
  Widget build(BuildContext context) {
    return FormField<bool>(
      initialValue: false,
      // Galat hilang begitu dicentang.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (v) => v == true
          ? null
          : 'Setujui Ketentuan Layanan dan Kebijakan Privasi untuk mendaftar',
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: field.value,
                onChanged: field.didChange,
                isError: field.hasError,
                activeColor: AppColors.primary,
                shape: const CircleBorder(),
                visualDensity: VisualDensity.compact,
                semanticLabel:
                    'Saya menyetujui Ketentuan Layanan dan Kebijakan Privasi Lalang',
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: GestureDetector(
                    onTap: () => field.didChange(!field.value!),
                    child: Text.rich(
                      TextSpan(
                        text: 'Saya menyetujui ',
                        children: [
                          ...legalLinks(context, fontSize: AppText.body),
                          const TextSpan(text: ' Lalang'),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: AppText.body,
                        height: 1.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Text(
                field.errorText!,
                style: const TextStyle(fontSize: AppText.caption, color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }
}
