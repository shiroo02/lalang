import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/umkm.dart';
import 'umkm_image.dart';

class ReviewDraft {
  const ReviewDraft({required this.rating, required this.text});

  final int rating;
  final String text;
}

/// Bottom sheet "Beri Ulasan".
/// Pakai: `final draft = await ReviewSheet.show(context, umkm: umkm);`
class ReviewSheet extends StatefulWidget {
  const ReviewSheet({super.key, required this.umkm});

  final Umkm umkm;

  static Future<ReviewDraft?> show(BuildContext context, {required Umkm umkm}) {
    return AppSheet.show<ReviewDraft>(context, ReviewSheet(umkm: umkm));
  }

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  static const int _maxChars = 500;
  static const Map<int, String> _labels = {
    1: 'Sangat kecewa',
    2: 'Kurang puas',
    3: 'Cukup',
    4: 'Puas',
    5: 'Sangat puas',
  };

  final _controller = TextEditingController();
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.pop(
      context,
      ReviewDraft(rating: _rating, text: _controller.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final umkm = widget.umkm;

    return AppSheet(
      title: 'Beri Ulasan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Lapak yang diulas
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                UmkmImage(
                  url: umkm.coverUrl,
                  category: umkm.category,
                  width: 60,
                  height: 60,
                  radius: 14,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        umkm.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppText.button,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [umkm.tagline, ?umkm.address].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppText.caption,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Text(
                  'Bagaimana pengalaman kamu?',
                  style: TextStyle(
                    fontSize: AppText.body,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        tooltip: '$i bintang',
                        onPressed: () => setState(() => _rating = i),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          i <= _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 40,
                          color: i <= _rating
                              ? AppColors.accentOrange
                              : AppColors.switchOff,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _rating == 0
                      ? 'Ketuk bintang untuk menilai'
                      : '$_rating dari 5 · ${_labels[_rating]}',
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: _rating == 0
                        ? FontWeight.w400
                        : FontWeight.w600,
                    color: _rating == 0
                        ? AppColors.textSecondary
                        : AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ceritakan pengalamanmu',
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Text(
                '${_controller.text.length} / $_maxChars',
                style: const TextStyle(
                  fontSize: AppText.caption,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppTextField(
            hint: 'Tulis ulasan Anda...',
            controller: _controller,
            keyboardType: TextInputType.multiline,
            inputFormatters: [LengthLimitingTextInputFormatter(_maxChars)],
            minLines: 4,
            maxLines: 6,
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Kirim Ulasan',
            trailingIcon: Icons.send_outlined,
            onPressed: _rating == 0 ? null : _submit,
          ),
        ],
      ),
    );
  }
}
