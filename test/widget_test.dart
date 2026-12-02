import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lapor_in_app/main.dart';
import 'package:lapor_in_app/repositories/lapor_in_repository.dart';
import 'package:lapor_in_app/services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Aplikasi menampilkan LoginPage saat belum login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('LAPOR-IN'), findsOneWidget);
    expect(find.text('NIM / NIP'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
  });

  test('ApiClient selalu menyertakan Accept & Authorization headers', () async {
    late http.Request captured;
    final mockClient = MockClient((request) async {
      captured = request;
      return http.Response(jsonEncode({'data': []}), 200);
    });

    final api = ApiClient(httpClient: mockClient);
    expect(
      api.baseUrl,
      'https://happy-spirit-production-dc95e51a.up.railway.app/api/v1',
    );

    await api.get('/complaints/me', token: 'tok-123');
    expect(captured.headers['Accept'], 'application/json');
    expect(captured.headers['Authorization'], 'Bearer tok-123');
  });

  test(
    'LaporInRepository login, createComplaint (bytes + client_ref), dan updateComplaintStatus (notes)',
    () async {
      final List<http.BaseRequest> requests = [];
      final mockClient = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/login')) {
          return http.Response(
            jsonEncode({
              'message': 'Login berhasil',
              'data': {
                'token': 'bearer-abc',
                'user': {
                  'id': 2,
                  'nim_nip': 'SRP001',
                  'name': 'Petugas Sarpras',
                  'role': 'petugas_sarpras',
                },
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/complaints') &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'data': {
                'id': 99,
                'ticket_code': 'LPR-TEST-01',
                'status': 'Menunggu',
              },
            }),
            201,
          );
        }
        if (request.url.path.endsWith('/complaints/99/status') &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map;
          expect(body['status'], 'Diproses');
          expect(body['notes'], 'Teknisi berangkat');
          return http.Response(
            jsonEncode({
              'data': {'id': 99, 'status': 'Diproses'},
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/reports/monthly')) {
          return http.Response(
            jsonEncode({'message': 'Akses ditolak. Khusus Kepala Bagian Sarpras.'}),
            403,
          );
        }
        return http.Response('{}', 200);
      });

      final repo = LaporInRepository(apiClient: ApiClient(httpClient: mockClient));

      await repo.login(nimNip: 'SRP001', password: 'password123');
      expect(await repo.getToken(), 'bearer-abc');
      expect(await repo.getRole(), 'petugas_sarpras');

      final ref = repo.generateClientRef();
      final created = await repo.createComplaint(
        clientRef: ref,
        facilityId: '1',
        category: 'fasilitas',
        title: 'Lampu Mati',
        description: 'Ruang 204 gelap',
        photoBytes: Uint8List.fromList([1, 2, 3, 4]),
        photoName: 'bukti.png',
      );
      expect(created['id'], 99);

      final multipartReq = requests[1] as http.Request;
      expect(multipartReq.headers['Accept'], 'application/json');
      expect(multipartReq.headers['Authorization'], 'Bearer bearer-abc');
      expect(multipartReq.body, contains(ref));
      expect(multipartReq.body, contains('name="photo"; filename="bukti.png"'));

      final updated = await repo.updateComplaintStatus(
        complaintId: '99',
        status: 'Diproses',
        notes: 'Teknisi berangkat',
      );
      expect(updated['status'], 'Diproses');

      expect(
        () => repo.getMonthlyReport(month: 12, year: 2026),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
    },
  );
}
