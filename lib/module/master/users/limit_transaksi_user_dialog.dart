import 'package:cms_core/models/index.dart';
import 'package:cms_core/module/setup/limit_transaksi/limit_transaksi_page.dart';
import 'package:cms_core/utils/colors.dart';
import 'package:cms_core/utils/currency_formatted.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _garis = Color(0xffDCE3DF);
const _teksSekunder = Color(0xff5F6B66);
const _merah = Color(0xffB42318);

final _rupiah = NumberFormat.decimalPattern('id_ID');

String formatNominal(double v) => _rupiah.format(v.round());

/// Popup pengaturan limit transaksi per TCODE untuk satu user.
/// Mengembalikan daftar limit baru saat "Terapkan", atau null saat batal.
Future<List<UserLimitTransaksi>?> showLimitTransaksiUserDialog(
  BuildContext context, {
  required String userid,
  required List<UserLimitTransaksi> current,
}) {
  return showDialog<List<UserLimitTransaksi>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _LimitTransaksiUserDialog(userid: userid, current: current),
  );
}

class _Baris {
  final String tcode;
  final String keterangan;
  bool aktif;
  final TextEditingController min;
  final TextEditingController max;
  final TextEditingController pending;
  String? error;

  _Baris(this.tcode, this.keterangan, UserLimitTransaksi? l)
      : aktif = l != null,
        min = TextEditingController(text: l == null ? '' : formatNominal(l.minNominal)),
        max = TextEditingController(text: l == null ? '' : formatNominal(l.maxNominal)),
        pending = TextEditingController(text: l == null ? '' : formatNominal(l.limitNominal));

  static double? _angka(TextEditingController c) {
    final digits = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : double.parse(digits);
  }

  /// Aturan: min >= 0, max >= min, min <= pending <= max. Kosong tidak sama dengan 0.
  String? validasi() {
    final mn = _angka(min), mx = _angka(max), pd = _angka(pending);
    if (mn == null) return 'Isi minimal (boleh 0).';
    if (mx == null) return 'Isi maksimal.';
    if (pd == null) return 'Isi pending.';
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

class _LimitTransaksiUserDialog extends StatefulWidget {
  final String userid;
  final List<UserLimitTransaksi> current;

  const _LimitTransaksiUserDialog({required this.userid, required this.current});

  @override
  State<_LimitTransaksiUserDialog> createState() => _LimitTransaksiUserDialogState();
}

class _LimitTransaksiUserDialogState extends State<_LimitTransaksiUserDialog> {
  late final List<_Baris> _baris;
  bool _sudahCoba = false;

  @override
  void initState() {
    super.initState();
    final byTcode = {for (final l in widget.current) l.tcode: l};
    // Sumber TCODE sementara = daftar di menu Setup Limit Transaksi.
    _baris = [
      for (final t in tcodeLimitTransaksi) _Baris(t['tcode']!, t['keterangan']!, byTcode.remove(t['tcode'])),
      // Limit tersimpan untuk TCODE di luar daftar tetap ditampilkan agar tidak hilang diam-diam.
      for (final l in byTcode.values) _Baris(l.tcode, l.keterangan, l),
    ]..sort((a, b) => a.tcode.compareTo(b.tcode));
  }

  @override
  void dispose() {
    for (final b in _baris) {
      b.dispose();
    }
    super.dispose();
  }

  int get _jumlahAktif => _baris.where((b) => b.aktif).length;

  void _validasiSemua() {
    for (final b in _baris) {
      b.error = b.aktif ? b.validasi() : null;
    }
  }

  void _terapkan() {
    setState(() {
      _sudahCoba = true;
      _validasiSemua();
    });
    if (_baris.any((b) => b.error != null)) return;
    Navigator.pop(context, _baris.where((b) => b.aktif).map((b) => b.toLimit()).toList());
  }

  void _ubah() {
    if (_sudahCoba) setState(_validasiSemua);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final adaError = _baris.any((b) => b.error != null);
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 820, maxHeight: size.height * 0.86),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Limit transaksi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                        const SizedBox(height: 3),
                        Text(
                          '${widget.userid.isEmpty ? 'User baru' : widget.userid} · Centang transaksi yang boleh dipakai, lalu isi nominalnya.',
                          style: const TextStyle(fontSize: 12.5, color: _teksSekunder),
                        ),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'Tutup', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            Container(
              color: const Color(0xffF4F7F5),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 9),
              child: const Text(
                'Minimal boleh 0. Maksimal tidak boleh di bawah minimal. Pending harus di antara minimal dan maksimal.',
                style: TextStyle(fontSize: 12, color: _teksSekunder),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                itemCount: _baris.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _kartu(_baris[i]),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      adaError ? 'Perbaiki isian yang ditandai merah.' : '$_jumlahAktif dari ${_baris.length} transaksi dipilih',
                      style: TextStyle(fontSize: 12.5, color: adaError ? _merah : _teksSekunder),
                    ),
                  ),
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: _terapkan,
                      style: ElevatedButton.styleFrom(backgroundColor: colorPrimary, foregroundColor: Colors.white),
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
            onTap: () => setState(() {
              b.aktif = !b.aktif;
              if (!b.aktif) b.error = null;
              if (b.aktif && b.min.text.isEmpty) b.min.text = '0';
            }),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
              child: Row(
                children: [
                  Checkbox(
                    value: b.aktif,
                    activeColor: colorPrimary,
                    onChanged: (v) => setState(() {
                      b.aktif = v ?? false;
                      if (!b.aktif) b.error = null;
                      if (b.aktif && b.min.text.isEmpty) b.min.text = '0';
                    }),
                  ),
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
                  if (!b.aktif) const Text('Tidak dipakai', style: TextStyle(fontSize: 12, color: _teksSekunder)),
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
