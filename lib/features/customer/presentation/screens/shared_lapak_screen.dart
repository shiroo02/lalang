import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/umkm_repository.dart';
import '../../models/umkm.dart';
import 'detail_lapak_screen.dart';

/// Tujuan tautan bagikan `#/lapak/<id>`: memuat lapak lalu menampilkan
/// detailnya. Tombol kembali menuju aplikasi seperti biasa.
class SharedLapakScreen extends StatefulWidget {
  const SharedLapakScreen({super.key, required this.lapakId});

  final String lapakId;

  @override
  State<SharedLapakScreen> createState() => _SharedLapakScreenState();
}

class _SharedLapakScreenState extends State<SharedLapakScreen> {
  // Future.sync: galat sebelum jaringan (server belum siap) juga tertangkap.
  late final Future<Umkm?> _lapak =
      Future.sync(() => UmkmRepository.byId(widget.lapakId));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _lapak,
      builder: (context, snap) {
        final lapak = snap.data;
        if (lapak != null) return DetailLapakScreen(umkm: lapak);
        final error = snap.error;
        return Scaffold(
          backgroundColor: AppColors.pageBg,
          body: Center(
            child: snap.connectionState != ConnectionState.done
                ? const CircularProgressIndicator()
                : Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error == null
                              ? 'Lapak ini sudah tidak tersedia.'
                              : AuthService.messageFor(error),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 20),
                        PrimaryButton(
                          label: 'Buka Lalang',
                          onPressed: () => Navigator.maybePop(context),
                        ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}
