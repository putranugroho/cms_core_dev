import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:cms_core/utils/colors.dart';
import 'package:cms_core/utils/currency_formatted.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

const _garis = Color(0xffDCE3DF);
const _teksSekunder = Color(0xff5F6B66);
const _teksPudar = Color(0xff8A948F);
const _hijau = Color(0xff1E7B4A);
const _hijauMuda = Color(0xffE3F4EA);
const _merah = Color(0xffB3261E);

final _rupiah = NumberFormat.decimalPattern('id_ID');
String _rp(double v) => 'Rp ${_rupiah.format(v.round())}';

/// Setup Limit Transaksi: batas nominal minimal dan maksimal per TCODE,
/// berlaku untuk semua user. Daftar TCODE berasal dari Setup Transaksi
/// Dashboard Core (status aktif). Klik baris untuk membuka form-nya tepat di
/// bawah baris itu. TCODE yang sudah punya batas = aktif dan boleh dipilih
/// di limit user.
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
                  else if (value.tcodeList.isEmpty)
                    const _Kosong(
                      judul: 'Belum ada TCODE aktif',
                      teks: 'Tambahkan atau aktifkan TCODE di Setup Transaksi Dashboard Core, lalu muat ulang halaman ini.',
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

class _Kosong extends StatelessWidget {
  final String judul;
  final String teks;
  const _Kosong({required this.judul, required this.teks});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _garis), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, color: _teksPudar, size: 32),
          const SizedBox(height: 8),
          Text(judul, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(teks, style: const TextStyle(color: _teksSekunder), textAlign: TextAlign.center),
        ],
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
              Text(
                'Atur batas nominal minimal dan maksimal setiap kode transaksi. Limit tiap user harus berada di dalam batas ini.',
                style: TextStyle(color: _teksSekunder),
              ),
            ],
          ),
        ),
        if (total > 0)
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
                    value: selesai / total,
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
                SizedBox(width: 110, child: Text('TCODE', style: _judul)),
                Expanded(flex: 3, child: Text('Transaksi', style: _judul)),
                Expanded(flex: 4, child: Text('Batas nominal', style: _judul)),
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
                  Text('Pilih filter Semua untuk melihat atau mengubah batasnya.', style: TextStyle(color: _teksSekunder)),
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
                width: 110,
                child: Text(row.tcode, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600)),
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

  Widget _field(String label, TextEditingController c) => TextField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [CurrencyInputFormatter()],
        onChanged: (_) => value.ubah(),
        onSubmitted: (_) => value.submit(),
        decoration: InputDecoration(
          labelText: label,
          prefixText: 'Rp ',
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final min = _field('Minimal', value.minCtrl);
    final max = _field('Maksimal', value.maxCtrl);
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
            builder: (context, c) => c.maxWidth < 560
                ? Column(children: [min, const SizedBox(height: 12), max])
                : Row(children: [
                    Expanded(child: min),
                    const SizedBox(width: 12),
                    Expanded(child: max),
                  ]),
          ),
          const SizedBox(height: 8),
          Text(
            value.error ?? 'Minimal boleh 0. Saat membuat atau mengubah user, minimal dan maksimal user harus berada di antara batas ini.',
            style: TextStyle(fontSize: 13, color: value.error != null ? _merah : _teksSekunder),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (row.isConfigured)
                TextButton.icon(
                  onPressed: value.saving ? null : value.hapusPengaturan,
                  style: TextButton.styleFrom(foregroundColor: _merah),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hapus batas'),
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

/// Satu baris TCODE beserta batas nominalnya.
class TcodeLimit {
  final String tcode;
  final String keterangan;
  double? minNominal;
  double? maxNominal;

  TcodeLimit({required this.tcode, required this.keterangan, this.minNominal, this.maxNominal});

  bool get isConfigured => minNominal != null && maxNominal != null;

  String? get ringkasan => isConfigured ? '${_rp(minNominal!)} – ${_rp(maxNominal!)}' : null;
}

class LimitTransaksiNotifier extends ChangeNotifier {
  final BuildContext context;
  LimitTransaksiNotifier({required this.context}) {
    muat();
  }

  bool loading = true;
  String? loadError;
  bool saving = false;

  List<TcodeLimit> tcodeList = [];

  bool hanyaBelumDiatur = false;
  String? selectedTcode;
  String? error;

  final TextEditingController minCtrl = TextEditingController();
  final TextEditingController maxCtrl = TextEditingController();

  /// Muat daftar TCODE aktif (Dashboard Core) beserta batasnya.
  Future<void> muat() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      final rows = await LimitTransaksiRepository.list();
      tcodeList = rows.map((r) => TcodeLimit(tcode: r.tcode, keterangan: r.keterangan, minNominal: r.minNominal, maxNominal: r.maxNominal)).toList();
    } catch (e) {
      loadError = e.toString().replaceFirst('Exception: ', '');
    }
    loading = false;
    notifyListeners();
  }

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
    minCtrl.text = row.minNominal == null ? '' : _rupiah.format(row.minNominal!.round());
    maxCtrl.text = row.maxNominal == null ? '' : _rupiah.format(row.maxNominal!.round());
    error = null;
    notifyListeners();
  }

  void cancel() {
    selectedTcode = null;
    error = null;
    notifyListeners();
  }

  void ubah() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  static double? _angka(TextEditingController c) {
    final digits = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : double.parse(digits);
  }

  /// Aturan: minimal boleh 0, maksimal wajib dan tidak di bawah minimal.
  static String? validasi(double? min, double? max) {
    if (min == null) return 'Isi minimal (boleh 0).';
    if (max == null) return 'Isi maksimal.';
    if (max < min) return 'Maksimal tidak boleh di bawah minimal.';
    return null;
  }

  Future<void> submit() async {
    final row = _terpilih;
    if (row == null) return;
    final min = _angka(minCtrl), max = _angka(maxCtrl);
    error = validasi(min, max);
    if (error != null) {
      notifyListeners();
      return;
    }
    saving = true;
    notifyListeners();
    try {
      await LimitTransaksiRepository.save(tcode: row.tcode, minNominal: min!, maxNominal: max!);
    } catch (e) {
      saving = false;
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return;
    }
    saving = false;
    row
      ..minNominal = min
      ..maxNominal = max;
    cancel();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Batas ${row.tcode} ${row.keterangan} disimpan: ${row.ringkasan}.')),
    );
  }

  Future<void> hapusPengaturan() async {
    final row = _terpilih;
    if (row == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus batas ${row.tcode}?'),
        content: Text(
          'Batas nominal ${row.keterangan} akan dikosongkan. Statusnya kembali menjadi Belum aktif, dan TCODE ini tidak bisa lagi dipilih di limit user.',
        ),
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
    row
      ..minNominal = null
      ..maxNominal = null;
    cancel();
  }

  @override
  void dispose() {
    minCtrl.dispose();
    maxCtrl.dispose();
    super.dispose();
  }
}
