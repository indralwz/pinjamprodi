import 'dart:convert';

import 'package:pinjamprodi/main.dart';
import 'package:pinjamprodi/core/theme.dart';
import 'package:pinjamprodi/models/models.dart';
import 'package:pinjamprodi/services/api.dart';
import 'package:pinjamprodi/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final userJson = <String, dynamic>{
  'id': 1,
  'name': 'Nadia Putri',
  'angkatan': 2024,
  'profile_complete': true,
  'email': 'mahasiswa@pinjamprodi.app',
  'nim': '24051234567',
  'department': 'Sistem Informasi',
  'phone': '081234567890',
  'role': 'student',
};
final itemJson = <String, dynamic>{
  'id': 1,
  'name': 'Proyektor Epson',
  'code': 'PRJ-001',
  'category': 'Presentasi',
  'organization': 'Prodi Sistem Informasi',
  'description':
      'Proyektor beserta kabel HDMI, remote, dan tas untuk kegiatan kampus.',
  'location': 'Loket TU Prodi',
  'total': 4,
  'maintenance': 0,
  'available': 3,
  'max_days': 5,
  'icon': 'projector',
  'color': 'blue',
  'is_favorite': false,
};
final loanJson = <String, dynamic>{
  'id': 1,
  'item_id': 1,
  'quantity': 1,
  'item_name': 'Proyektor Epson',
  'item_icon': 'projector',
  'item_color': 'blue',
  'reference': 'PP-00001',
  'status': 'approved',
  'purpose': 'Presentasi tugas kelompok di kampus.',
  'organization': 'Prodi Sistem Informasi',
  'location': 'Loket TU Prodi',
  'borrower_name': 'Nadia Putri',
  'borrower_nim': '24051234567',
  'borrower_phone': '081234567890',
  'admin_note': '',
  'return_condition': '',
  'start_date': dateKey(jakartaToday),
  'end_date': dateKey(jakartaToday),
  'overdue': false,
  'pickup_expired': false,
  'events': [
    {
      'status': 'approved',
      'note': 'Stok ditahan.',
      'actor_name': 'Nadia Putri',
      'created_at': '2026-11-01T10:00:00+07:00',
    },
  ],
};

class MemoryTokens implements TokenStore {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async {
    token = value;
  }

  @override
  Future<void> clear() async {
    token = null;
  }
}

AppState createState({bool admin = false, bool signedIn = true}) {
  final profile = {...userJson, if (admin) 'role': 'admin'};
  final api = Api(
    client: MockClient((request) async {
      final path = request.url.path;
      final dynamic response = switch (path) {
        final p when p.endsWith('/auth/login') => {
          'access_token': 'test-token',
          'user': profile,
        },
        final p when p.endsWith('/me') => profile,
        final p when p.endsWith('/items') => [itemJson],
        final p when p.endsWith('/items/1/availability') => {'available': 3},
        final p when p.endsWith('/items/1') => itemJson,
        final p when p.endsWith('/loans') && request.method == 'POST' =>
          loanJson,
        final p when p.endsWith('/loans') => [loanJson],
        final p when p.endsWith('/loans/1') => loanJson,
        final p when p.endsWith('/notifications') => [],
        final p when p.endsWith('/dashboard') => {
          'item_types': 1,
          'total_units': 4,
          'active': 0,
          'pending': 1,
          'completed': 0,
        },
        _ => {},
      };
      return http.Response(
        jsonEncode(response),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
  final state = AppState(api: api, store: MemoryTokens())..ready = true;
  if (signedIn) {
    state.user = User.fromJson(profile);
    state.items = [Inventory.fromJson(itemJson)];
    state.loans = [Loan.fromJson(loanJson)];
    state.stats = {
      'item_types': 1,
      'total_units': 4,
      'active': 0,
      'pending': 1,
      'completed': 0,
    };
    api.token = 'test-token';
  }
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'));
    await loader.load();
  });
  test('API sends bearer credentials and decodes Indonesian errors', () async {
    final api = Api(
      baseUrl: 'http://localhost:8000',
      client: MockClient((r) async {
        expect(r.headers['authorization'], 'Bearer session');
        expect(r.url.path, '/api/items');
        return http.Response(
          jsonEncode({'detail': 'Stok tidak tersedia pada tanggal tersebut.'}),
          409,
        );
      }),
    )..token = 'session';
    await expectLater(
      api.request('GET', '/items'),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 409)),
    );
    api.close();
  });

  test('Expired session clears user and private data', () async {
    final store = MemoryTokens()..token = 'expired';
    final api = Api(
      client: MockClient(
        (r) async => http.Response('{"detail":"Sesi berakhir."}', 401),
      ),
    );
    final state = AppState(api: api, store: store);
    await state.initialize();
    expect(state.ready, isTrue);
    expect(state.user, isNull);
    expect(state.items, isEmpty);
    expect(await store.read(), isNull);
    expect(state.startupError, isNull);
    api.close();
  });

  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('Student screens fit width $width and route correctly', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = createState();
      await tester.pumpWidget(PinjamProdiApp(state: state));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final nav = tester.element(find.byType(Navigator).first);
      for (final route in [
        '/item',
        '/loan',
        '/edit-profile',
        '/notifications',
        '/help',
        '/favorites',
      ]) {
        Navigator.of(nav).pushNamed(
          route,
          arguments: route == '/item' || route == '/loan' ? 1 : null,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
        Navigator.of(nav).pop();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
      state.api.close();
    });
  }

  testWidgets('Login and registration fit a small phone; demo uses API', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = createState(signedIn: false);
    await tester.pumpWidget(PinjamProdiApp(state: state));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final signup = find.text('Daftar');
    await tester.ensureVisible(signup);
    await tester.tap(signup);
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    final signin = find.text('Masuk');
    await tester.ensureVisible(signin);
    await tester.tap(signin);
    await tester.pumpAndSettle();
    final demo = find.text('Mahasiswa');
    await tester.ensureVisible(demo);
    await tester.tap(demo);
    await tester.pumpAndSettle();
    expect(state.user?.name, 'Nadia Putri');
    expect(state.api.token, 'test-token');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.api.close();
  });

  testWidgets('Admin editor and approval dialog fit a small phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = createState(admin: true);
    await tester.pumpWidget(PinjamProdiApp(state: state));
    await tester.pumpAndSettle();
    final nav = tester.element(find.byType(Navigator).first);
    Navigator.of(nav).pushNamed('/edit-item', arguments: state.items.first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Simpan inventaris'));
    expect(tester.takeException(), isNull);
    Navigator.of(nav).pop();
    await tester.pumpAndSettle();
    Navigator.of(nav).pushNamed('/loan', arguments: 1);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Konfirmasi pengambilan'));
    await tester.tap(find.text('Konfirmasi pengambilan'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Kembali'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.api.close();
  });

  testWidgets(
    'Registration gates the catalog until all four fields reach the server',
    (tester) async {
      final profile = {
        ...userJson,
        'name': '',
        'nim': null,
        'department': '',
        'angkatan': null,
        'profile_complete': false,
      };
      bool sentProfile = false;
      final store = MemoryTokens();
      final state = AppState(
        api: Api(
          client: MockClient((request) async {
            final path = request.url.path;
            Object result;
            if (path.endsWith('/register')) {
              expect(
                (jsonDecode(request.body) as Json).keys,
                unorderedEquals(['email', 'password']),
              );
              result = {'access_token': 'session', 'user': profile};
            } else if (path.endsWith('/me')) {
              if (request.method == 'PATCH') {
                final data = jsonDecode(request.body) as Json;
                expect(data, {
                  'name': 'Nadia Putri',
                  'nim': '01234567890',
                  'department': 'S1 Sistem Informasi',
                  'angkatan': 2024,
                });
                profile.addAll({...data, 'profile_complete': true});
                sentProfile = true;
              }
              result = profile;
            } else {
              expect(sentProfile, true);
              result = path.endsWith('/dashboard')
                  ? <String, dynamic>{}
                  : <dynamic>[];
            }
            return http.Response(jsonEncode(result), 200);
          }),
        ),
        store: store,
      )..ready = true;
      await tester.pumpWidget(PinjamProdiApp(state: state));
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Daftar');
      await tester.enterText(
        find.byType(TextFormField).first,
        'n@kampus.ac.id',
      );
      await tester.enterText(find.byType(TextFormField).last, 'Contoh123');
      await tap('Buat akun');
      expect(find.text('Lengkapi biodata'), findsOneWidget);
      expect(find.text('Katalog'), findsNothing);
      await tap('Simpan & lanjutkan');
      expect(sentProfile, false);
      for (final (i, v) in [
        'Nadia Putri',
        '01234567890',
        '2024',
        'S1 Sistem Informasi',
      ].indexed) {
        await tester.enterText(find.byType(TextFormField).at(i), v);
      }
      await tap('Simpan & lanjutkan');
      expect(find.text('Katalog'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await state.initialize();
      expect(state.user?.profileComplete, true);
      expect(state.user?.nim, '01234567890');
      state.api.close();
    },
  );

  testWidgets(
    'One tap from item to pickup ticket, with no student check-out button',
    (tester) async {
      final state = createState();
      await tester.pumpWidget(PinjamProdiApp(state: state));
      await tester.pumpAndSettle();
      final card = find.text('Proyektor Epson').first;
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('Total milik prodi'), findsOneWidget);
      expect(find.text('Sisa tersedia'), findsOneWidget);
      await tester.tap(find.text('Pinjam'));
      await tester.pumpAndSettle();
      expect(find.text('PP-00001'), findsOneWidget);
      expect(find.text('Konfirmasi pengambilan'), findsNothing);
      expect(find.text('Menunggu konfirmasi TU'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      state.api.close();
    },
  );
}
