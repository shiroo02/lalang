import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: depend_on_referenced_packages
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../lib/core/backend/remote_profile.dart';
import '../lib/core/lbs/location_service.dart';
import '../lib/core/session/profile_store.dart';
import '../lib/core/session/session_store.dart';
import '../lib/features/customer/data/category_store.dart';
import '../lib/features/customer/data/favorites_store.dart';
import '../lib/features/customer/data/notifications_store.dart';
import '../lib/features/customer/data/umkm_repository.dart';
import '../lib/features/customer/models/scan_params.dart';
import '../lib/features/customer/models/umkm.dart';
import '../lib/features/mitra/data/lapak_store.dart';

/// Server tiruan berisi beberapa lapak, untuk tes layar pelanggan dan mitra.
const _email = 'adit.pratama@contoh.id';
const _lat = -2.8528, _lon = 118.8032;

const _categories = [
  ('c1', 'Toko Kelontong', 'toko'),
  ('c2', 'Kopi', 'umkm'),
  ('c3', 'Makanan & Minuman', 'umkm'),
  ('c4', 'Servis Elektronik', 'jasa'),
  ('c5', 'Tambal Ban', 'jasa'),
];

Map<String, dynamic> _lapak(
        int i, String name, int cat, bool open, int meters) =>
    {
      'id': 'l$i',
      'name': name,
      'category_id': _categories[cat].$1,
      'category_name': _categories[cat].$2,
      'grp': _categories[cat].$3,
      'distance_m': meters,
      'avg_rating': 4.8,
      'review_count': 24,
      'is_open': open,
      'price_min': 10000,
      'price_max': 35000,
      'address': 'Jl. Poros Tapalang Barat No. 14, Dusun Dungkait',
      'description': 'Menyajikan kopi susu gula aren, teh tarik, serta kue '
          'tradisional khas Mamuju yang dibuat segar setiap pagi.',
      'lat': _lat + i * 0.001,
      'lon': _lon + (i.isEven ? 0.002 : -0.002),
      'hours': [
        for (var d = 0; d < 7; d++)
          {
            'day': d,
            'active': d != 6,
            'open_time': '07:00:00',
            'close_time': '21:30:00',
          },
      ],
      'photos': <Object>[],
    };

final _lapaks = [
  _lapak(1, 'Toko Sembako Amanah Dungkait', 0, true, 53),
  _lapak(2, 'Kios Berkah', 0, false, 140),
  _lapak(3, 'Kopi & Kue Pesisir', 1, true, 180),
  _lapak(4, 'Tenun & Oleh-oleh', 2, false, 420),
  _lapak(5, 'Bengkel Motor Mandiri', 4, true, 2100),
];

/// Lapak milik mitra: satu keliling yang buka, satu ditolak, satu menunggu.
final _mitraLapaks = [
  for (final (i, type, status) in [
    (0, 'roaming', 'approved'),
    (1, 'fixed', 'rejected'),
    (2, 'fixed', 'pending'),
  ])
    {
      ..._lapaks[i],
      'type': type,
      'status': status,
      'is_open': status == 'approved',
      'decision_note': 'Foto lapak kurang jelas.',
      'whatsapp': '081234567890',
      'category': {
        'id': _lapaks[i]['category_id'],
        'name': _lapaks[i]['category_name'],
      },
      'hours': [
        for (var d = 1; d <= 7; d++)
          {
            'day': d,
            'active': d != 7,
            'open_time': '07:00:00',
            'close_time': '21:30:00',
          },
      ],
    },
];

/// `true`: daftar berkas Storage gagal dibaca.
bool fakeStorageFails = false;

/// Alamat setiap permintaan, untuk memeriksa pemuatan ulang.
final fakeRequests = <String>[];

/// Bila diisi: semua jawaban ditahan sampai selesai (keadaan memuat).
Completer<void>? fakeHold;

/// `true`: status akun di server 'restricted'.
bool fakeRestricted = false;

/// `true`: RPC hapus akun sendiri dijawab galat.
bool fakeDeleteFails = false;

/// `true`: mitra belum punya lapak.
bool fakeMitraEmpty = false;

/// `true`: semua permintaan data dijawab galat.
bool fakeDataFails = false;

http.Response _reply(http.Request request) {
  final path = request.url.path;
  fakeRequests.add(path);
  if (fakeDataFails && path.contains('/rest/') ||
      fakeDeleteFails && path.endsWith('/delete_own_account')) {
    return http.Response('{"message":"gagal","code":"500"}', 500,
        request: request);
  }
  if (fakeStorageFails && path.contains('/storage/')) {
    return http.Response('{}', 500, request: request);
  }
  Object body = const <Object>[];
  if (path.endsWith('/categories')) {
    body = [
      for (final (id, name, grp) in _categories)
        {
          'id': id,
          'name': name,
          'grp': grp,
          'icon_path': null,
          'active': true,
          'sort_order': 0,
        },
    ];
  } else if (path.endsWith('/profiles') &&
      request.url.queryParameters['select'] == 'status') {
    body = [
      {'status': fakeRestricted ? 'restricted' : 'active'},
    ];
  } else if (path.endsWith('/nearby_lapak')) {
    body = _lapaks;
  } else if (path.endsWith('/lapak') &&
      request.url.queryParameters.containsKey('owner_id')) {
    body = fakeMitraEmpty ? const <Object>[] : _mitraLapaks;
  } else if (path.endsWith('/lapak_daily_stats')) {
    final today = DateTime.now().toUtc().add(const Duration(hours: 8));
    body = [
      for (final (i, id) in ['l1', 'l3'].indexed)
        for (var d = 0; d < 7; d++)
          {
            'lapak_id': id,
            'day': today
                .subtract(Duration(days: d))
                .toIso8601String()
                .substring(0, 10),
            'views': 120 + d * 15 + i * 10,
            'route_clicks': 12,
            'wa_clicks': 18,
          },
    ];
  } else if (path.endsWith('/lapak')) {
    // `id=eq.l1` atau `id=in.(l1,l3)`
    final id = request.url.queryParameters['id'] ?? '';
    body = [for (final l in _lapaks) if (id.contains(l['id'] as String)) l];
  } else if (path.endsWith('/lapak_ratings')) {
    body = [
      {'lapak_id': 'l3', 'avg_rating': 4.8, 'review_count': 24},
    ];
  } else if (path.endsWith('/reviews')) {
    body = [
      {
        'id': 'r1',
        'lapak_id': 'l3',
        'user_id': 'u1',
        'author_name': 'Rina Oktavia',
        'rating': 5,
        'body': 'Kopinya pas manisnya dan pelayanannya ramah.',
        'hidden': false,
        'created_at': '2026-12-01T00:00:00+00:00',
      },
    ];
  } else if (path.endsWith('/lapak_news')) {
    body = [
      {
        'id': 'n1',
        'lapak_id': (request.url.queryParameters['lapak_id'] ?? 'eq.l3')
            .replaceFirst('eq.', ''),
        'title': 'Kue cucur hangat dan jalangkote baru matang!',
        'body': 'isi',
        'created_at': '2026-12-01T00:00:00+00:00',
        'lapak': {'name': 'Kopi & Kue Pesisir'},
        'photos': <Object>[],
      },
    ];
  } else if (path.endsWith('/admin_dashboard')) {
    body = const <String, int>{};
  } else if (path.endsWith('/admin_trend')) {
    body = [for (var i = 0; i < 84; i++) {'value': i}];
  } else if (path.endsWith('/token')) {
    body = {
      'access_token': 'token-tes',
      'token_type': 'bearer',
      'refresh_token': 'token-tes',
      'user': {
        'id': 'u1',
        'aud': 'authenticated',
        'email': _email,
        'app_metadata': <String, Object>{},
        'user_metadata': <String, Object>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    };
  } else if (path.endsWith('/favorites')) {
    body = [
      {'lapak_id': 'l1'},
      {'lapak_id': 'l3'},
    ];
  } else if (path.endsWith('/notifications')) {
    body = [
      for (final (i, read) in [false, true].indexed)
        {
          'id': 'n$i',
          'title': 'Kabar dari Kopi & Kue Pesisir',
          'body': 'Promo kopi susu gula aren dan kue tradisional hangat '
              'tersedia hingga pukul 18.00!',
          'lapak_id': 'l3',
          'news_id': 'n1',
          'read': read,
          'created_at': DateTime.now()
              .toUtc()
              .subtract(Duration(days: i * 2))
              .toIso8601String(),
          'news': null,
        },
    ];
  }
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
    request: request,
  );
}

/// Lembar bagikan tiruan, dipasang oleh [startFakeServer].
class FakeShare extends SharePlatform {
  final shared = <ShareParams>[];
  bool fails = false;

  @override
  Future<ShareResult> share(ShareParams params) async {
    if (fails) throw Exception('tidak didukung');
    shared.add(params);
    return const ShareResult('ok', ShareResultStatus.success);
  }
}

final fakeShare = FakeShare();

class _MemoryStorage extends GotrueAsyncStorage {
  final _data = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _data[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _data[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _data.remove(key);
}

/// Huruf bawaan tes selebar kotak; Roboto membuat ukuran teks realistis.
/// Berkasnya disimpan di repo: nama di cache Flutter SDK berbeda huruf
/// besar/kecilnya antara Windows dan Linux.
Future<void> loadRoboto() async {
  final loader = FontLoader('Roboto');
  for (final weight in ['regular', 'medium', 'bold', 'black']) {
    final bytes = File('test/fonts/roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Panggil sekali di `setUpAll`. Mengembalikan lapak dan pengaturan scan.
Future<(List<Umkm>, ScanParams)> startFakeServer() async {
  // Penyimpanan ubin flutter_map menanyakan folder cache perangkat.
  final cache = Directory.systemTemp.createTempSync('lalang_tes').path;
  TestWidgetsFlutterBinding.ensureInitialized()
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => cache,
      );
  SharePlatform.instance = fakeShare;
  await Supabase.initialize(
    url: 'https://contoh.supabase.co',
    publishableKey: 'kunci-tes',
    httpClient: MockClient((r) async {
      await fakeHold?.future;
      return _reply(r);
    }),
    authOptions: FlutterAuthClientOptions(
      localStorage: const EmptyLocalStorage(),
      pkceAsyncStorage: _MemoryStorage(),
      detectSessionInUri: false,
      autoRefreshToken: false,
    ),
  );
  LocationStore.instance.update(UserLocation(
    latitude: _lat,
    longitude: _lon,
    accuracyMeters: 0,
    timestamp: DateTime(2026),
    isManual: true, // tanpa GPS
  ));
  final list =
      await UmkmRepository.nearby(lat: _lat, lon: _lon, radiusM: 2000);
  return (
    list,
    ScanParams(
      radiusMeters: 2000,
      categories: CategoryStore.instance.all,
      userLat: _lat,
      userLon: _lon,
    ),
  );
}

/// Masuk sebagai pelanggan "u1" (setelah [startFakeServer]).
Future<void> signInFakeCustomer() async {
  await Supabase.instance.client.auth
      .signInWithPassword(email: _email, password: 'kata-sandi-tes');
  ProfileStore.instance.applyRemote(const RemoteProfile(
    id: 'u1',
    role: 'customer',
    status: 'active',
    fullName: 'Adit Pratama',
    email: _email,
  ));
  SessionStore.instance.signIn();
  await FavoritesStore.instance.load();
  await NotificationsStore.instance.load();
}

/// Masuk sebagai mitra dengan tiga lapak (setelah [startFakeServer]).
Future<void> signInFakeMitra() async {
  await Supabase.instance.client.auth
      .signInWithPassword(email: _email, password: 'kata-sandi-tes');
  ProfileStore.instance.applyRemote(const RemoteProfile(
    id: 'u1',
    role: 'mitra',
    status: 'active',
    fullName: 'Budi Santoso',
    email: _email,
  ));
  SessionStore.instance.signIn();
  await LapakStore.instance.load();
}

/// Membuka sheet atau dialog begitu tampil.
class OpenOnStart extends StatefulWidget {
  const OpenOnStart(this.open, {super.key});

  final void Function(BuildContext context) open;

  @override
  State<OpenOnStart> createState() => _OpenOnStartState();
}

class _OpenOnStartState extends State<OpenOnStart> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// Menampilkan [screen] di HP kecil dengan teks besar, menggulir sampai bawah,
/// dan memastikan [text] tampil. Galat overflow otomatis menggagalkan tes.
Future<void> expectFitsSmallPhone(
  WidgetTester tester,
  Widget screen,
  String text,
) async {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 1.5;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: 'Roboto'),
    home: screen,
  ));
  for (var i = 0; i < 5; i++) {
    // Jawaban server tiruan diurai di isolate, jadi butuh waktu nyata.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  final list = find.byWidgetPredicate((w) =>
      w is Scrollable && w.axisDirection == AxisDirection.down);
  final target = find.textContaining(text).hitTestable();
  var found = false;
  // Gulir sampai bawah agar seluruh isi ikut ditata.
  for (var i = 0; i < 20; i++) {
    found = found || target.evaluate().isNotEmpty;
    if (list.evaluate().isEmpty) break;
    // Dari tepi kiri: usapan di tengah bisa mengenai peta, bukan halaman.
    await tester.dragFrom(
        tester.getRect(list.first).centerLeft + const Offset(6, 0),
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(found, isTrue, reason: '"$text" tidak tampil');

  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 1));
}
