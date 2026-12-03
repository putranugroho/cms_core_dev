import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:cms_core/repository/saving_product_repository.dart';
import 'package:cms_core/utils/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// TCODE transaction-service (docs/api/trx-code.md). Sementara di-hardcode;
/// nanti diambil dari Dashboard Core.
const List<Map<String, String>> tcodeLimitTransaksi = [
  {'tcode': '1100', 'keterangan': 'Tarik Tunai'},
  {'tcode': '2300', 'keterangan': 'Pindah Buku'},
  {'tcode': '4600', 'keterangan': 'Setor Tunai'},
  {'tcode': '6100', 'keterangan': 'Pembukaan Deposito'},
  {'tcode': '6200', 'keterangan': 'Pembayaran Tagihan Kredit'},
  {'tcode': '6300', 'keterangan': 'Transaksi Umum'},
  {'tcode': '6400', 'keterangan': 'Penutupan Deposito'},
];

const _garis = Color(0xffDCE3DF);
const _teksSekunder = Color(0xff5F6B66);
const _teksPudar = Color(0xff8A948F);
const _hijau = Color(0xff1E7B4A);
const _hijauMuda = Color(0xffE3F4EA);
const _merah = Color(0xffB3261E);

/// Setup Limit Transaksi: akun debet dan kredit per TCODE. Klik baris untuk
/// membuka form-nya tepat di bawah baris itu. Tersimpan di middleware
/// (tabel setup_limit_transaksi); TCODE yang diatur = aktif.
class LimitTransaksiPage extends StatelessWidget {
  const LimitTransaksiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LimitTransaksiNotifier(context: context),
      child: Consumer<LimitTransaksiNotifier>(
        builder: (context, value, _) => SafeArea(
          child: Scaffold(
            backgroundColor: const Color(0xffF3F5F4),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(value: value),
                  const SizedBox(height: 16),
                  if (value.loading)
                    const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
                  else if (value.loadError != null)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(children: [
                        Text(value.loadError!, style: const TextStyle(color: _merah), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: value.muat, child: const Text('Coba lagi')),
                      ]),
                    )
                  else ...[
                    _Filter(value: value),
                    const SizedBox(height: 12),
                    _Tabel(value: value),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final LimitTransaksiNotifier value;
  const _Header({required this.value});

  @override
  Widget build(BuildContext context) {
    final selesai = value.jumlahDiatur;
    final total = value.tcodeList.length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Limit Transaksi', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
              SizedBox(height: 4),
              Text('Atur akun debet dan kredit untuk setiap kode transaksi.', style: TextStyle(color: _teksSekunder)),
            ],
          ),
        ),
        SizedBox(
          width: 220,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$selesai dari $total TCODE aktif', style: const TextStyle(fontSize: 13, color: _teksSekunder)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : selesai / total,
                  minHeight: 6,
                  color: colorPrimary,
                  backgroundColor: const Color(0xffE4E9E6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Filter extends StatelessWidget {
  final LimitTransaksiNotifier value;
  const _Filter({required this.value});

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, bool aktif, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: aktif,
            onSelected: (_) => onTap(),
            showCheckmark: false,
            selectedColor: colorPrimary.withValues(alpha: 0.12),
            labelStyle: TextStyle(color: aktif ? colorPrimary : _teksSekunder, fontWeight: aktif ? FontWeight.w600 : FontWeight.w400),
            side: BorderSide(color: aktif ? colorPrimary : _garis),
            backgroundColor: Colors.white,
          ),
        );
    return Row(
      children: [
        chip('Semua', !value.hanyaBelumDiatur, () => value.setFilter(false)),
        chip('Belum aktif (${value.tcodeList.length - value.jumlahDiatur})', value.hanyaBelumDiatur, () => value.setFilter(true)),
      ],
    );
  }
}

class _Tabel extends StatelessWidget {
  final LimitTransaksiNotifier value;
  const _Tabel({required this.value});

  static const _judul = TextStyle(fontSize: 12, color: _teksSekunder, fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final rows = value.barisTampil;
    return Container(
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _garis), borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                SizedBox(width: 80, child: Text('TCODE', style: _judul)),
                Expanded(flex: 3, child: Text('Transaksi', style: _judul)),
                Expanded(flex: 4, child: Text('Pengaturan', style: _judul)),
                SizedBox(width: 130, child: Text('Status', style: _judul)),
                SizedBox(width: 24),
              ],
            ),
          ),
          if (rows.isEmpty)
            Container(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: _garis))),
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: const Column(
                children: [
                  Icon(Icons.task_alt, color: _hijau, size: 32),
                  SizedBox(height: 8),
                  Text('Semua TCODE sudah aktif', style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('Pilih filter Semua untuk melihat atau mengubah pengaturannya.', style: TextStyle(color: _teksSekunder)),
                ],
              ),
            ),
          for (final row in rows) ...[
            _Baris(value: value, row: row),
            if (value.selectedTcode == row.tcode) _FormBaris(value: value, row: row),
          ],
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  final LimitTransaksiNotifier value;
  final TcodeLimit row;
  const _Baris({required this.value, required this.row});

  @override
  Widget build(BuildContext context) {
    final terbuka = value.selectedTcode == row.tcode;
    return Material(
      color: terbuka ? colorPrimary.withValues(alpha: 0.07) : Colors.white,
      child: InkWell(
        onTap: () => value.toggle(row),
        child: Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: _garis))),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(row.tcode, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600)),
              ),
              Expanded(flex: 3, child: Text(row.keterangan, overflow: TextOverflow.ellipsis)),
              Expanded(
                flex: 4,
                child: Text(
                  row.ringkasan ?? 'Belum ada',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: row.isConfigured ? _teksSekunder : _teksPudar),
                ),
              ),
              SizedBox(width: 130, child: Align(alignment: Alignment.centerLeft, child: _StatusChip(diatur: row.isConfigured))),
              SizedBox(
                width: 24,
                child: Icon(terbuka ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: _teksPudar),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool diatur;
  const _StatusChip({required this.diatur});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: diatur ? _hijauMuda : const Color(0xffEEF1EF),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        diatur ? 'Aktif' : 'Belum aktif',
        style: TextStyle(fontSize: 12, color: diatur ? _hijau : _teksSekunder, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _FormBaris extends StatelessWidget {
  final LimitTransaksiNotifier value;
  final TcodeLimit row;
  const _FormBaris({required this.value, required this.row});

  @override
  Widget build(BuildContext context) {
    final debet = _SisiCard(value: value, debet: true);
    final kredit = _SisiCard(value: value, debet: false);
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xffF8FAF9),
        border: Border(top: BorderSide(color: _garis)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, c) => c.maxWidth < 640
                ? Column(
                    children: [
                      debet,
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Icon(Icons.arrow_downward, color: _teksPudar),
                      ),
                      kredit,
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: debet),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(Icons.arrow_forward, color: _teksPudar),
                        ),
                        Expanded(child: kredit),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 20,
            child: Text(value.error ?? '', style: const TextStyle(fontSize: 13, color: _merah)),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (row.isConfigured)
                TextButton.icon(
                  onPressed: value.saving ? null : value.hapusPengaturan,
                  style: TextButton.styleFrom(foregroundColor: _merah),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hapus pengaturan'),
                ),
              const Spacer(),
              OutlinedButton(
                onPressed: value.cancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _teksSekunder,
                  side: const BorderSide(color: _garis),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: value.saving ? null : value.submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: value.saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Simpan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SisiCard extends StatelessWidget {
  final LimitTransaksiNotifier value;
  final bool debet;
  const _SisiCard({required this.value, required this.debet});

  @override
  Widget build(BuildContext context) {
    final jenis = debet ? value.jenisDebit : value.jenisKredit;
    final noCtrl = debet ? value.noDebit : value.noKredit;
    final nama = debet ? value.namaDebit : value.namaKredit;
    final cariGagal = debet ? value.cariGagalDebit : value.cariGagalKredit;
    final mencari = value.isVerifying == (debet ? 'd' : 'k');

    Widget petunjuk;
    if (jenis == '1') {
      if (nama.isNotEmpty) {
        petunjuk = Row(children: [
          const Icon(Icons.check_circle, size: 16, color: _hijau),
          const SizedBox(width: 6),
          Expanded(child: Text(nama, style: const TextStyle(fontSize: 13, color: _hijau, fontWeight: FontWeight.w600))),
        ]);
      } else if (cariGagal != null) {
        petunjuk = Text(cariGagal, style: const TextStyle(fontSize: 12, color: _merah));
      } else {
        petunjuk = const Text('Isi kode GL lalu tekan Cari.', style: TextStyle(fontSize: 12, color: _teksPudar));
      }
    } else if (jenis != null) {
      petunjuk = Text(
        'Tidak perlu nomor rekening; akun diambil dari ${LimitTransaksiNotifier.jenisOptions[jenis]!.toLowerCase()} yang bertransaksi.',
        style: const TextStyle(fontSize: 12, color: _teksPudar),
      );
    } else {
      petunjuk = const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _garis), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(debet ? 'Debet' : 'Kredit', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          Text(debet ? 'Dana keluar dari' : 'Dana masuk ke', style: const TextStyle(fontSize: 12, color: _teksSekunder)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('${debet ? 'd' : 'k'}-${value.selectedTcode}-$jenis'),
            initialValue: jenis,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Jenis akun',
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            items: LimitTransaksiNotifier.jenisOptions.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (v) => value.ubahJenis(debet, v),
          ),
          if (jenis == '1') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: noCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => value.noDiubah(debet),
                    onSubmitted: (_) => value.cari(debet),
                    decoration: InputDecoration(
                      labelText: 'Kode GL',
                      hintText: '0110102',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: mencari ? null : () => value.cari(debet),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorPrimary,
                    side: const BorderSide(color: colorPrimary),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: mencari ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Cari'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          petunjuk,
        ],
      ),
    );
  }
}

/// Satu baris TCODE beserta pengaturan debet/kredit-nya.
class TcodeLimit {
  final String tcode;
  final String keterangan;
  String? jenisDebit;
  String noDebit = '';
  String namaDebit = '';
  String? jenisKredit;
  String noKredit = '';
  String namaKredit = '';

  TcodeLimit({required this.tcode, required this.keterangan});

  bool get isConfigured => (jenisDebit ?? '').isNotEmpty && (jenisKredit ?? '').isNotEmpty;

  String? get ringkasan {
    if (!isConfigured) return null;
    String sisi(String? j, String no) => '${LimitTransaksiNotifier.jenisOptions[j] ?? j}${no.isEmpty ? '' : ' $no'}';
    return '${sisi(jenisDebit, noDebit)}  →  ${sisi(jenisKredit, noKredit)}';
  }

  void kosongkan() {
    jenisDebit = null;
    noDebit = '';
    namaDebit = '';
    jenisKredit = null;
    noKredit = '';
    namaKredit = '';
  }
}

class LimitTransaksiNotifier extends ChangeNotifier {
  final BuildContext context;
  LimitTransaksiNotifier({required this.context}) {
    muat();
  }

  bool loading = true;
  String? loadError;
  bool saving = false;

  /// Muat setup dari server ke daftar TCODE.
  Future<void> muat() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      final rows = await LimitTransaksiRepository.list();
      final byTcode = {for (final r in rows) r.tcode: r};
      for (final t in tcodeList) {
        final r = byTcode[t.tcode];
        t.kosongkan();
        if (r == null) continue;
        t
          ..jenisDebit = r.jenisDebit
          ..noDebit = r.noDebit
          ..namaDebit = r.namaDebit
          ..jenisKredit = r.jenisKredit
          ..noKredit = r.noKredit
          ..namaKredit = r.namaKredit;
      }
    } catch (e) {
      loadError = e.toString().replaceFirst('Exception: ', '');
    }
    loading = false;
    notifyListeners();
  }

  static const Map<String, String> jenisOptions = {
    '1': 'GL',
    '2': 'Tabungan',
    '3': 'Deposito',
    '4': 'Kredit',
    '5': 'Collector',
    '6': 'Teller',
  };

  final List<TcodeLimit> tcodeList = tcodeLimitTransaksi.map((e) => TcodeLimit(tcode: e['tcode']!, keterangan: e['keterangan']!)).toList();

  bool hanyaBelumDiatur = false;
  String? selectedTcode;
  String? error;

  /// 'd' atau 'k' saat tombol Cari sisi itu sedang berjalan.
  String? isVerifying;

  // Draft form baris yang terbuka.
  String? jenisDebit;
  String? jenisKredit;
  String namaDebit = '';
  String namaKredit = '';
  String? cariGagalDebit;
  String? cariGagalKredit;
  final TextEditingController noDebit = TextEditingController();
  final TextEditingController noKredit = TextEditingController();

  int get jumlahDiatur => tcodeList.where((e) => e.isConfigured).length;

  /// Baris yang sedang dibuka tetap tampil walau filter "Belum aktif".
  List<TcodeLimit> get barisTampil => hanyaBelumDiatur ? tcodeList.where((e) => !e.isConfigured || e.tcode == selectedTcode).toList() : tcodeList;

  TcodeLimit? get _terpilih {
    for (final t in tcodeList) {
      if (t.tcode == selectedTcode) return t;
    }
    return null;
  }

  void setFilter(bool belum) {
    hanyaBelumDiatur = belum;
    notifyListeners();
  }

  void toggle(TcodeLimit row) {
    if (selectedTcode == row.tcode) {
      cancel();
      return;
    }
    selectedTcode = row.tcode;
    jenisDebit = row.jenisDebit;
    noDebit.text = row.noDebit;
    namaDebit = row.namaDebit;
    jenisKredit = row.jenisKredit;
    noKredit.text = row.noKredit;
    namaKredit = row.namaKredit;
    cariGagalDebit = null;
    cariGagalKredit = null;
    error = null;
    notifyListeners();
  }

  void cancel() {
    selectedTcode = null;
    error = null;
    notifyListeners();
  }

  void ubahJenis(bool debet, String? v) {
    if (debet) {
      jenisDebit = v;
      noDebit.clear();
      namaDebit = '';
      cariGagalDebit = null;
    } else {
      jenisKredit = v;
      noKredit.clear();
      namaKredit = '';
      cariGagalKredit = null;
    }
    error = null;
    notifyListeners();
  }

  /// Kode diubah: nama hasil Cari sebelumnya tidak berlaku lagi.
  void noDiubah(bool debet) {
    if (debet) {
      namaDebit = '';
      cariGagalDebit = null;
    } else {
      namaKredit = '';
      cariGagalKredit = null;
    }
    error = null;
    notifyListeners();
  }

  /// Cari nama GL dari master GL (kode harus sama persis).
  Future<void> cari(bool debet) async {
    final kode = (debet ? noDebit : noKredit).text.trim();
    String? gagal;
    String nama = '';
    if (kode.isEmpty) {
      gagal = 'Isi kode GL dulu.';
    } else {
      isVerifying = debet ? 'd' : 'k';
      notifyListeners();
      try {
        final hasil = await SavingProductRepository.searchCoa(keyword: kode);
        final gl = hasil.where((e) => e.kodeCoa.trim() == kode).toList();
        if (gl.isNotEmpty) {
          nama = gl.first.namaCoa;
        } else {
          gagal = 'Kode GL $kode tidak ditemukan. Periksa lagi kodenya.';
        }
      } catch (e) {
        gagal = 'Master GL tidak bisa dihubungi. Coba lagi.';
      }
      isVerifying = null;
    }
    if (debet) {
      namaDebit = nama;
      cariGagalDebit = gagal;
    } else {
      namaKredit = nama;
      cariGagalKredit = gagal;
    }
    error = null;
    notifyListeners();
  }

  Future<void> submit() async {
    final row = _terpilih;
    if (row == null) return;
    if ((jenisDebit ?? '').isEmpty || (jenisKredit ?? '').isEmpty) {
      error = 'Pilih jenis akun debet dan kredit dulu.';
    } else if (jenisDebit == '1' && namaDebit.isEmpty) {
      error = 'Tekan Cari untuk memastikan kode GL debet benar.';
    } else if (jenisKredit == '1' && namaKredit.isEmpty) {
      error = 'Tekan Cari untuk memastikan kode GL kredit benar.';
    } else {
      error = null;
    }
    if (error != null) {
      notifyListeners();
      return;
    }
    final data = SetupLimitRow(
      tcode: row.tcode,
      keterangan: row.keterangan,
      jenisDebit: jenisDebit!,
      noDebit: noDebit.text.trim(),
      namaDebit: namaDebit,
      jenisKredit: jenisKredit!,
      noKredit: noKredit.text.trim(),
      namaKredit: namaKredit,
    );
    saving = true;
    notifyListeners();
    try {
      await LimitTransaksiRepository.save(data);
    } catch (e) {
      saving = false;
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return;
    }
    saving = false;
    row
      ..jenisDebit = data.jenisDebit
      ..noDebit = data.noDebit
      ..namaDebit = data.namaDebit
      ..jenisKredit = data.jenisKredit
      ..noKredit = data.noKredit
      ..namaKredit = data.namaKredit;
    cancel();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('TCODE ${row.tcode} ${row.keterangan} aktif.')),
    );
  }

  Future<void> hapusPengaturan() async {
    final row = _terpilih;
    if (row == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus pengaturan ${row.tcode}?'),
        content: Text('Akun debet dan kredit untuk ${row.keterangan} akan dikosongkan. Statusnya kembali menjadi Belum aktif, dan TCODE ini tidak bisa lagi dipilih di limit user.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _merah, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    saving = true;
    notifyListeners();
    try {
      await LimitTransaksiRepository.delete(row.tcode);
    } catch (e) {
      saving = false;
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return;
    }
    saving = false;
    row.kosongkan();
    cancel();
  }

  @override
  void dispose() {
    noDebit.dispose();
    noKredit.dispose();
    super.dispose();
  }
}
