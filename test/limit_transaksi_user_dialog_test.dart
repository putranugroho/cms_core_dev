import 'package:cms_core/models/index.dart';
import 'package:cms_core/module/master/users/limit_transaksi_user_dialog.dart';
import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SetupLimitRow _aktif(String t, String k) =>
    SetupLimitRow(tcode: t, keterangan: k, jenisDebit: '6', noDebit: '', namaDebit: '', jenisKredit: '2', noKredit: '', namaKredit: '');

final _daftarAktif = [_aktif('6300', 'Transaksi Umum'), _aktif('1100', 'Tarik Tunai'), _aktif('4600', 'Setor Tunai')];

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

    // Minimal otomatis 0, maksimal & pending kosong.
    expect(key.currentState!.ambil(), isNull);
    await tester.pump();
    expect(find.text('Isi maksimal.'), findsOneWidget);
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

  testWidgets('hanya TCODE aktif, urut angka, nol valid, kosong boleh diambil', (tester) async {
    final key = await pasang(tester, const [
      UserLimitTransaksi(tcode: '1100', keterangan: 'Tarik Tunai', minNominal: 0, maxNominal: 0, limitNominal: 0),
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
}
