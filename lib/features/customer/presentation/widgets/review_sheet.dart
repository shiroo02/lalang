import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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

  static Future<ReviewDraft?> show(
    BuildContext context, {
    required Umkm umkm,
  }) {
    return showModalBottomSheet<ReviewDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => ReviewSheet(umkm: umkm),
    );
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

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Beri Ulasan',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  Material(
                    color: AppColors.fieldFill,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(Icons.close, size: 20, color: AppColors.navy),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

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
                      asset: umkm.photoAsset,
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
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [umkm.tagline, ?umkm.address].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              const Center(
                child: Text(
                  'Bagaimana pengalaman kamu?',
                  style: TextStyle(fontSize: 15, color: AppColors.navy),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    GestureDetector(
                      onTap: () => setState(() => _rating = i),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Icon(
                          i <= _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 48,
                          color: AppColors.star,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  _rating == 0
                      ? 'Ketuk bintang untuk menilai'
                      : '$_rating dari 5 · ${_labels[_rating]}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: _rating == 0 ? FontWeight.w400 : FontWeight.w700,
                    color: _rating == 0
                        ? AppColors.textSecondary
                        : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              const Text(
                'Ceritakan pengalamanmu',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                decoration: BoxDecoration(
                  color: AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _controller,
                      minLines: 4,
                      maxLines: 6,
                      maxLength: _maxChars,
                      style: const TextStyle(fontSize: 15, color: AppColors.navy),
                      decoration: const InputDecoration(
                        hintText: 'Tulis ulasan Anda...',
                        hintStyle: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${_controller.text.length} / $_maxChars',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Kirim Ulasan',
                onPressed: _rating == 0 ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
