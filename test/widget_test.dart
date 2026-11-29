import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_in_app/main.dart';

void main() {
  testWidgets('Aplikasi menampilkan LoginPage saat belum login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    // Memastikan proses pemeriksaan sesi berjalan.
    await tester.pump();

    // Menunggu pemeriksaan sesi sementara selesai.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    // Memastikan halaman login muncul.
    expect(find.text('LAPOR-IN'), findsOneWidget);
    expect(find.text('NIM / NIP'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
  });
}
