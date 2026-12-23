import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/widgets/empty_state.dart';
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
          backgroundColor: Colors.white,
          body: Center(
            child: snap.connectionState != ConnectionState.done
                ? const CircularProgressIndicator()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(28),
                    child: EmptyState(
                      icon: Icons.storefront_outlined,
                      title: error == null
                          ? 'Lapak ini sudah tidak tersedia.'
                          : AuthService.messageFor(error),
                      actions: [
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
