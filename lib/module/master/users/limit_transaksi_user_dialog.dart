import 'package:cms_core/models/index.dart';
import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:cms_core/utils/colors.dart';
import 'package:cms_core/utils/currency_formatted.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _garis = Color(0xffDCE3DF);
const _teksSekunder = Color(0xff5F6B66);
const _merah = Color(0xffB42318);

final _rupiah = NumberFormat.decimalPattern('id_ID');

String formatNominal(double v) => _rupiah.format(v.round());

class _Baris {
  final String tcode;
  final String keterangan;

  /// Batas dari Setup Limit Transaksi (berlaku untuk semua user).
  final double batasMin;
  final double batasMax;
  bool aktif;
  final TextEditingController min;
  final TextEditingController max;
  final TextEditingController pending;
  String? error;

  _Baris(SetupLimitRow s, UserLimitTransaksi? l)
      : tcode = s.tcode,
        keterangan = s.keterangan,
        batasMin = s.minNominal ?? 0,
        batasMax = s.maxNominal ?? 0,
        aktif = l != null,
        min = TextEditingController(text: l == null ? '' : formatNominal(l.minNominal)),
        max = TextEditingController(text: l == null ? '' : formatNominal(l.maxNominal)),
        pending = TextEditingController(text: l == null ? '' : formatNominal(l.limitNominal));

  static double? _angka(TextEditingController c) {
    final digits = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : double.parse(digits);
  }

  String get batasTeks => 'Batas Rp ${formatNominal(batasMin)} – Rp ${formatNominal(batasMax)}';

  /// Aturan: batas setup <= min <= max <= batas setup, min <= pending <= max.
  /// Kosong tidak sama dengan 0.
  String? validasi() {
    final mn = _angka(min), mx = _angka(max), pd = _angka(pending);
    if (mn == null) return 'Isi minimal.';
    if (mx == null) return 'Isi maksimal.';
    if (pd == null) return 'Isi pending.';
    if (mn < batasMin) return 'Minimal tidak boleh di bawah batas setup (Rp ${formatNominal(batasMin)}).';
    if (mx > batasMax) return 'Maksimal tidak boleh di atas batas setup (Rp ${formatNominal(batasMax)}).';
    if (mx < mn) return 'Maksimal tidak boleh di bawah minimal.';
    if (pd < mn) return 'Pending tidak boleh di bawah minimal.';
    if (pd > mx) return 'Pending tidak boleh di atas maksimal.';
    return null;
  }

  UserLimitTransaksi toLimit() => UserLimitTransaksi(
        tcode: tcode,
        keterangan: keterangan,
        minNominal: _angka(min) ?? 0,
        maxNominal: _angka(max) ?? 0,
        limitNominal: _angka(pending) ?? 0,
      );

  void dispose() {
    min.dispose();
    max.dispose();
    pending.dispose();
  }
}

/// Daftar limit transaksi per TCODE untuk satu user: hanya TCODE aktif di
/// Setup Limit Transaksi, urut angka. Dipakai sebagai langkah 2 form user.
class LimitTransaksiEditor extends StatefulWidget {
  final List<UserLimitTransaksi> current;
  final List<SetupLimitRow> aktif;

  /// Dipanggil setiap pilihan atau status error berubah.
  final void Function(int dipilih, bool adaError)? onChanged;

  const LimitTransaksiEditor({super.key, required this.current, required this.aktif, this.onChanged});

  @override
  State<LimitTransaksiEditor> createState() => LimitTransaksiEditorState();
}

class LimitTransaksiEditorState extends State<LimitTransaksiEditor> {
  late final List<_Baris> _baris;
  bool _sudahCoba = false;

  @override
  void initState() {
    super.initState();
    final byTcode = {for (final l in widget.current) l.tcode: l};
    _baris = [
      for (final t in widget.aktif) _Baris(t, byTcode[t.tcode]),
    ]..sort((a, b) => a.tcode.compareTo(b.tcode));
  }

  @override
  void dispose() {
    for (final b in _baris) {
      b.dispose();
    }
    super.dispose();
  }

  int get jumlahDipilih => _baris.where((b) => b.aktif).length;
  int get jumlahTotal => _baris.length;
  bool get adaError => _baris.any((b) => b.error != null);

  void _validasiSemua() {
    for (final b in _baris) {
      b.error = b.aktif ? b.validasi() : null;
    }
  }

  void _kabari() => widget.onChanged?.call(jumlahDipilih, adaError);

  /// Validasi semua baris yang dicentang. Null bila ada isian salah
  /// (baris yang salah ditandai merah).
  List<UserLimitTransaksi>? ambil() {
    setState(() {
      _sudahCoba = true;
      _validasiSemua();
    });
    _kabari();
    if (adaError) return null;
    return _baris.where((b) => b.aktif).map((b) => b.toLimit()).toList();
  }

  void _ubah() {
    if (_sudahCoba) setState(_validasiSemua);
    _kabari();
  }

  void _toggle(_Baris b, bool aktif) {
    setState(() {
      b.aktif = aktif;
      if (!b.aktif) b.error = null;
      if (b.aktif && b.min.text.isEmpty) b.min.text = formatNominal(b.batasMin);
      if (b.aktif && b.max.text.isEmpty) b.max.text = formatNominal(b.batasMax);
    });
    _kabari();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xffF4F7F5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 9),
          child: const Text(
            'Centang minimal satu transaksi. Minimal dan maksimal harus di dalam batas setup tiap transaksi. '
            'Pending harus di antara minimal dan maksimal.',
            style: TextStyle(fontSize: 12, color: _teksSekunder),
          ),
        ),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            itemCount: _baris.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _kartu(_baris[i]),
          ),
        ),
      ],
    );
  }

  Widget _kartu(_Baris b) {
    final error = b.error != null;
    return Container(
      decoration: BoxDecoration(
        color: b.aktif ? Colors.white : const Color(0xffFAFBFA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: error ? _merah : (b.aktif ? colorPrimary.withValues(alpha: 0.45) : _garis)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _toggle(b, !b.aktif),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
              child: Row(
                children: [
                  Checkbox(value: b.aktif, activeColor: colorPrimary, onChanged: (v) => _toggle(b, v ?? false)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xffEEF2F0), borderRadius: BorderRadius.circular(4)),
                    child: Text(b.tcode, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      b.keterangan,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: b.aktif ? const Color(0xFF0F172A) : _teksSekunder),
                    ),
                  ),
                  Text(b.aktif ? b.batasTeks : 'Tidak dipakai', style: const TextStyle(fontSize: 12, color: _teksSekunder)),
                ],
              ),
            ),
          ),
          if (b.aktif)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(builder: (context, c) {
                    final fields = [
                      _field('Minimal', b.min),
                      _field('Maksimal', b.max),
                      _field('Pending', b.pending),
                    ];
                    if (c.maxWidth < 520) {
                      return Column(children: [
                        for (var i = 0; i < fields.length; i++) ...[if (i > 0) const SizedBox(height: 10), fields[i]],
                      ]);
                    }
                    return Row(children: [
                      for (var i = 0; i < fields.length; i++) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: fields[i])],
                    ]);
                  }),
                  if (error) ...[
                    const SizedBox(height: 8),
                    Text(b.error!, style: const TextStyle(fontSize: 12, color: _merah)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController c) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      onChanged: (_) => _ubah(),
      style: const TextStyle(fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        prefixText: 'Rp ',
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}
