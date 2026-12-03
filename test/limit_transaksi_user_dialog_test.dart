import 'package:cms_core/models/index.dart';
import 'package:cms_core/module/master/users/limit_transaksi_user_dialog.dart';
import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SetupLimitRow _aktif(String t, String k) =>
    SetupLimitRow(tcode: t, keterangan: k, jenisDebit: '6', noDebit: '', namaDebit: '', jenisKredit: '2', noKredit: '', namaKredit: '');

final _daftarAktif = [_aktif('6300', 'Transaksi Umum'), _aktif('1100', 'Tarik Tunai'), _aktif('4600', 'Setor Tunai')];

void main() {
  Future<void> isi(WidgetTester tester, String label, String nilai) async {
    await tester.enterText(find.widgetWithText(TextField, label), nilai);
    await tester.pump();
  }

  testWidgets('validasi dan hasil Terapkan', (tester) async {
    List<UserLimitTransaksi>? hasil;
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => hasil = await showLimitTransaksiUserDialog(context, userid: 'KYUU', current: const [], aktif: _daftarAktif),
          child: const Text('buka'),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.text('0 dari 3 transaksi dipilih'), findsOneWidget);
    await tester.tap(find.text('Setor Tunai'));
    await tester.pump();
    expect(find.text('1 dari 3 transaksi dipilih'), findsOneWidget);

    // Minimal otomatis 0, maksimal & pending kosong.
    await tester.tap(find.text('Terapkan'));
    await tester.pump();
    expect(find.text('Isi maksimal.'), findsOneWidget);

    await isi(tester, 'Maksimal', '1000');
    await isi(tester, 'Pending', '2000');
    expect(find.text('Pending tidak boleh di atas maksimal.'), findsOneWidget);

    await isi(tester, 'Minimal', '1500');
    expect(find.text('Maksimal tidak boleh di bawah minimal.'), findsOneWidget);

    await isi(tester, 'Maksimal', '5000');
    await isi(tester, 'Pending', '1000');
    expect(find.text('Pending tidak boleh di bawah minimal.'), findsOneWidget);

    await isi(tester, 'Pending', '1500');
    expect(find.text('Perbaiki isian yang ditandai merah.'), findsNothing);

    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(hasil, isNotNull);
    expect(hasil!.length, 1);
    expect(hasil!.first.tcode, '4600');
    expect(hasil!.first.minNominal, 1500);
    expect(hasil!.first.maxNominal, 5000);
    expect(hasil!.first.limitNominal, 1500);
  });

  testWidgets('hanya TCODE aktif, urut angka, nol valid, batal null', (tester) async {
    List<UserLimitTransaksi>? hasil = const [];
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => hasil = await showLimitTransaksiUserDialog(context, userid: 'KYUU', current: const [
            UserLimitTransaksi(tcode: '1100', keterangan: 'Tarik Tunai', minNominal: 0, maxNominal: 0, limitNominal: 0),
            UserLimitTransaksi(tcode: '9999', keterangan: 'Lain', minNominal: 1, maxNominal: 3, limitNominal: 2),
          ], aktif: _daftarAktif),
          child: const Text('buka'),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    // 9999 tidak aktif: tidak tampil. Urutan sesuai angka TCODE.
    expect(find.text('1 dari 3 transaksi dipilih'), findsOneWidget);
    expect(find.text('9999'), findsNothing);
    expect(tester.getTopLeft(find.text('1100')).dy < tester.getTopLeft(find.text('4600')).dy, isTrue);
    expect(tester.getTopLeft(find.text('4600')).dy < tester.getTopLeft(find.text('6300')).dy, isTrue);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(hasil, isNull);

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(hasil!.map((e) => e.tcode), ['1100']);
  });
}
