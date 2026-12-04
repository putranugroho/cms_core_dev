import 'package:cms_core/models/index.dart';
import 'package:cms_core/module/master/users/limit_transaksi_user_dialog.dart';
import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SetupLimitRow _aktif(String t, String k, [double min = 0, double max = 10000000]) =>
    SetupLimitRow(tcode: t, keterangan: k, minNominal: min, maxNominal: max);

final _daftarAktif = [_aktif('6300', 'Transaksi Umum'), _aktif('1100', 'Tarik Tunai', 10000, 100000), _aktif('4600', 'Setor Tunai')];

void main() {
  Future<GlobalKey<LimitTransaksiEditorState>> pasang(
    WidgetTester tester,
    List<UserLimitTransaksi> current, {
    void Function(int, bool)? onChanged,
  }) async {
    final key = GlobalKey<LimitTransaksiEditorState>();
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: LimitTransaksiEditor(key: key, current: current, aktif: _daftarAktif, onChanged: onChanged)),
    ));
    return key;
  }

  Future<void> isi(WidgetTester tester, String label, String nilai) async {
    await tester.enterText(find.widgetWithText(TextField, label), nilai);
    await tester.pump();
  }

  testWidgets('validasi dan hasil ambil()', (tester) async {
    var dipilih = -1;
    var adaError = false;
    final key = await pasang(tester, const [], onChanged: (d, e) {
      dipilih = d;
      adaError = e;
    });

    await tester.tap(find.text('Setor Tunai'));
    await tester.pump();
    expect(dipilih, 1);

    // Minimal & maksimal otomatis = batas setup (0 – 10.000.000), pending kosong.
    expect(find.text('Batas Rp 0 – Rp 10.000.000'), findsOneWidget);
    expect(key.currentState!.ambil(), isNull);
    await tester.pump();
    expect(find.text('Isi pending.'), findsOneWidget);
    expect(adaError, isTrue);

    await isi(tester, 'Maksimal', '1000');
    await isi(tester, 'Pending', '2000');
    expect(find.text('Pending tidak boleh di atas maksimal.'), findsOneWidget);

    await isi(tester, 'Minimal', '1500');
    expect(find.text('Maksimal tidak boleh di bawah minimal.'), findsOneWidget);

    await isi(tester, 'Maksimal', '5000');
    await isi(tester, 'Pending', '1000');
    expect(find.text('Pending tidak boleh di bawah minimal.'), findsOneWidget);

    await isi(tester, 'Pending', '1500');
    expect(adaError, isFalse);

    final hasil = key.currentState!.ambil();
    expect(hasil, isNotNull);
    expect(hasil!.length, 1);
    expect(hasil.first.tcode, '4600');
    expect(hasil.first.minNominal, 1500);
    expect(hasil.first.maxNominal, 5000);
    expect(hasil.first.limitNominal, 1500);
  });

  testWidgets('hanya TCODE aktif, urut angka, limit lama terbaca, kosong boleh diambil', (tester) async {
    final key = await pasang(tester, const [
      UserLimitTransaksi(tcode: '1100', keterangan: 'Tarik Tunai', minNominal: 10000, maxNominal: 100000, limitNominal: 10000),
      UserLimitTransaksi(tcode: '9999', keterangan: 'Lain', minNominal: 1, maxNominal: 3, limitNominal: 2),
    ]);
    // 9999 tidak aktif: tidak tampil. Urutan sesuai angka TCODE.
    expect(key.currentState!.jumlahDipilih, 1);
    expect(key.currentState!.jumlahTotal, 3);
    expect(find.text('9999'), findsNothing);
    expect(tester.getTopLeft(find.text('1100')).dy < tester.getTopLeft(find.text('4600')).dy, isTrue);
    expect(tester.getTopLeft(find.text('4600')).dy < tester.getTopLeft(find.text('6300')).dy, isTrue);
    expect(key.currentState!.ambil()!.map((e) => e.tcode), ['1100']);

    // Tanpa centang: daftar kosong (form user yang menolak).
    await tester.tap(find.text('Tarik Tunai'));
    await tester.pump();
    expect(key.currentState!.ambil(), isEmpty);
  });

  testWidgets('limit user harus di dalam batas setup', (tester) async {
    final key = await pasang(tester, const []);
    await tester.tap(find.text('Tarik Tunai'));
    await tester.pump();
    expect(find.text('Batas Rp 10.000 – Rp 100.000'), findsOneWidget);

    await isi(tester, 'Minimal', '5000');
    await isi(tester, 'Pending', '50000');
    expect(key.currentState!.ambil(), isNull);
    await tester.pump();
    expect(find.text('Minimal tidak boleh di bawah batas setup (Rp 10.000).'), findsOneWidget);

    await isi(tester, 'Minimal', '10000');
    await isi(tester, 'Maksimal', '110000');
    expect(find.text('Maksimal tidak boleh di atas batas setup (Rp 100.000).'), findsOneWidget);

    await isi(tester, 'Maksimal', '100000');
    final hasil = key.currentState!.ambil()!;
    expect(hasil.single.tcode, '1100');
    expect(hasil.single.minNominal, 10000);
    expect(hasil.single.maxNominal, 100000);
    expect(hasil.single.limitNominal, 50000);
  });
}
