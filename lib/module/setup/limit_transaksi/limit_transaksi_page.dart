import 'package:cms_core/repository/saving_product_repository.dart';
import 'package:cms_core/utils/colors.dart';
import 'package:cms_core/utils/informationdialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// TCODE transaction-service (docs/api/trx-code.md). Sementara di-hardcode;
/// nanti diambil dari Dashboard Core.
const List<Map<String, String>> tcodeLimitTransaksi = [
  {'tcode': '4600', 'keterangan': 'Setor Tunai'},
  {'tcode': '1100', 'keterangan': 'Tarik Tunai'},
  {'tcode': '2300', 'keterangan': 'Pindah Buku'},
  {'tcode': '6100', 'keterangan': 'Pembukaan Deposito'},
  {'tcode': '6200', 'keterangan': 'Pembayaran Tagihan Kredit'},
  {'tcode': '6300', 'keterangan': 'Transaksi Umum'},
  {'tcode': '6400', 'keterangan': 'Penutupan Deposito'},
];

/// Setup Limit Transaksi: daftar TCODE dan konfigurasi DEBET/KREDIT per TCODE,
/// bentuknya sama dengan menu Transaksi Collector di CIS. Konfigurasi baru
/// disimpan di memori (hilang saat halaman dimuat ulang) sampai API-nya ada.
class LimitTransaksiPage extends StatelessWidget {
  const LimitTransaksiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LimitTransaksiNotifier(context: context),
      child: Consumer<LimitTransaksiNotifier>(
        builder: (context, value, child) => SafeArea(
          child: Scaffold(
            backgroundColor: const Color(0xffF3F5F4),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: value.keyForm,
                      child: Column(
                        children: [
                          _buildInfoBanner(),
                          const SizedBox(height: 16),
                          _buildMasterSection(value),
                          if (value.showDetail) ...[
                            const SizedBox(height: 24),
                            _buildDetailSection(value),
                            const SizedBox(height: 20),
                            _buildButtonSection(value),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
      color: colorPrimary,
      child: const Text(
        'Limit Transaksi',
        style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xffE6F4FC),
        border: Border.all(color: const Color(0xffB3DDF5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: colorPrimary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Daftar TCODE beserta status konfigurasinya ditampilkan di bawah ini.',
              style: TextStyle(fontSize: 13, color: Color(0xFF1F4A63)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMasterSection(LimitTransaksiNotifier value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffDCE3DF)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(flex: 2, child: Text('TCODE', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
              SizedBox(width: 12),
              Expanded(flex: 4, child: Text('Keterangan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
              SizedBox(width: 12),
              Expanded(flex: 1, child: Text('Status', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
              SizedBox(width: 12),
              SizedBox(width: 100),
            ],
          ),
          const SizedBox(height: 12),
          ...value.tcodeList.map((row) {
            final code = row.tcode;
            final isSelected = value.selectedTcode == code;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(flex: 2, child: _readonlyBox(code)),
                  const SizedBox(width: 12),
                  Expanded(flex: 4, child: _readonlyBox(row.keterangan)),
                  const SizedBox(width: 12),
                  Expanded(flex: 1, child: _statusBox(row.isConfigured)),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 100,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isSelected ? Colors.green : colorPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => value.openTcode(row),
                      child: Text(isSelected ? 'Tampil' : 'Pilih'),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDetailSection(LimitTransaksiNotifier value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xffF8FAF9),
        border: Border.all(color: const Color(0xffDCE3DF)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              color: colorPrimary,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10)),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 120,
                  child: Text('Transaksi Code', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white)),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(flex: 2, child: _readonlyFieldOnPrimary(value.selectedTcodeController, 'TCODE')),
                      const SizedBox(width: 12),
                      Expanded(flex: 4, child: _readonlyFieldOnPrimary(value.ketTcode, 'Keterangan')),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sisiSection(
            value,
            judul: 'DEBET',
            labelJenis: 'Jenis Debit',
            labelNo: 'No Debit',
            labelNama: 'Nama Rek Debit',
            jenis: value.selectedJenisDebit,
            noCtrl: value.noDebit,
            namaCtrl: value.namaDebit,
            onJenis: value.onJenisDebitChanged,
            onCari: value.verifyDebit,
            validatorJenis: value.validateJenisDebit,
            validatorNo: value.validateNoDebit,
            tombolAtas: !value.isEditMode,
          ),
          const SizedBox(height: 20),
          _sisiSection(
            value,
            judul: 'KREDIT',
            labelJenis: 'Jenis Kredit',
            labelNo: 'No Kredit',
            labelNama: 'Nama Rek Kredit',
            jenis: value.selectedJenisKredit,
            noCtrl: value.noKredit,
            namaCtrl: value.namaKredit,
            onJenis: value.onJenisKreditChanged,
            onCari: value.verifyKredit,
            validatorJenis: value.validateJenisKredit,
            validatorNo: value.validateNoKredit,
            tombolAtas: false,
          ),
        ],
      ),
    );
  }

  Widget _sisiSection(
    LimitTransaksiNotifier value, {
    required String judul,
    required String labelJenis,
    required String labelNo,
    required String labelNama,
    required String? jenis,
    required TextEditingController noCtrl,
    required TextEditingController namaCtrl,
    required ValueChanged<String?> onJenis,
    required VoidCallback onCari,
    required String? Function(String?) validatorJenis,
    required String? Function(String?) validatorNo,
    required bool tombolAtas,
  }) {
    final noDisabled = LimitTransaksiNotifier.isNoRekDisabled(jenis);
    final noRequired = LimitTransaksiNotifier.isNoRekRequired(jenis);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffDCE3DF)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 120,
                child: Text(judul, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: colorPrimary)),
              ),
              const Spacer(),
              if (tombolAtas) ...[
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: value.closeTcode,
                  child: const Text('Tutup'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: value.enableEdit,
                  child: const Text('Ubah'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(width: 120, child: Text(labelJenis, style: const TextStyle(fontSize: 12))),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('$judul-$jenis-${value.isEditMode}'),
                  initialValue: jenis,
                  decoration: InputDecoration(
                    hintText: 'Pilih $labelJenis',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  items: value.isEditMode
                      ? LimitTransaksiNotifier.jenisOptions.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList()
                      : (jenis != null ? [DropdownMenuItem(value: jenis, child: Text(LimitTransaksiNotifier.jenisOptions[jenis] ?? jenis))] : []),
                  onChanged: value.isEditMode ? onJenis : null,
                  validator: validatorJenis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (noRequired || !noDisabled) ...[
            Row(
              children: [
                SizedBox(width: 120, child: Text(labelNo, style: const TextStyle(fontSize: 12))),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: noCtrl,
                          readOnly: !value.isEditMode || noDisabled,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(
                            hintText: noDisabled ? 'Tidak diperlukan untuk jenis ini' : 'Nomor Rekening ${judul == 'DEBET' ? 'Debit' : 'Kredit'}',
                            filled: true,
                            fillColor: noDisabled ? const Color(0xffF0F0F0) : Colors.white,
                          ),
                          validator: validatorNo,
                        ),
                      ),
                      if (value.isEditMode && noRequired) ...[
                        const SizedBox(width: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: value.isVerifying ? null : onCari,
                          child: value.isVerifying
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Cari'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(width: 120, child: Text(labelNama, style: const TextStyle(fontSize: 12))),
                Expanded(child: _readonlyField(namaCtrl, 'Nama Rekening ${judul == 'DEBET' ? 'Debit' : 'Kredit'}')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildButtonSection(LimitTransaksiNotifier value) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: value.cancel,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Batal'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: value.submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Simpan'),
          ),
        ),
      ],
    );
  }

  Widget _readonlyBox(String text) {
    return Container(
      height: 52,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xffF8FAF9),
        border: Border.all(color: const Color(0xffDCE3DF)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(fontSize: 14), overflow: TextOverflow.ellipsis),
    );
  }

  Widget _statusBox(bool isConfigured) {
    return Container(
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isConfigured ? Colors.green.shade50 : Colors.red.shade50,
        border: Border.all(color: isConfigured ? Colors.green : Colors.red),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isConfigured ? 'Y' : 'N',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isConfigured ? Colors.green.shade700 : Colors.red.shade700,
        ),
      ),
    );
  }

  Widget _readonlyField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xffF8FAF9),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _readonlyFieldOnPrimary(TextEditingController controller, String label) {
    const garis = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: Colors.white38),
    );
    return TextFormField(
      controller: controller,
      readOnly: true,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
        floatingLabelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.15),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: garis,
        enabledBorder: garis,
        focusedBorder: garis.copyWith(borderSide: const BorderSide(color: Colors.white)),
      ),
    );
  }
}

/// Satu baris TCODE beserta konfigurasi DEBET/KREDIT-nya (di memori).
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

  bool get isConfigured => (jenisDebit ?? '').isNotEmpty || (jenisKredit ?? '').isNotEmpty;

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
  LimitTransaksiNotifier({required this.context});

  final GlobalKey<FormState> keyForm = GlobalKey<FormState>();

  final List<TcodeLimit> tcodeList = tcodeLimitTransaksi.map((e) => TcodeLimit(tcode: e['tcode']!, keterangan: e['keterangan']!)).toList();

  bool isVerifying = false;
  bool showDetail = false;
  bool isEditMode = true;
  String? selectedTcode;

  static const Map<String, String> jenisOptions = {
    '1': 'GL',
    '2': 'Tabungan',
    '3': 'Deposito',
    '4': 'Kredit',
    '5': 'Collector',
    '6': 'Teller',
  };

  /// Hanya GL (jenis 1) yang wajib dan boleh mengisi no rekening.
  static bool isNoRekRequired(String? jenis) => jenis == '1';
  static bool isNoRekDisabled(String? jenis) => jenis != null && jenis.isNotEmpty && jenis != '1';

  String? selectedJenisDebit;
  String? selectedJenisKredit;

  final TextEditingController selectedTcodeController = TextEditingController();
  final TextEditingController ketTcode = TextEditingController();
  final TextEditingController noDebit = TextEditingController();
  final TextEditingController namaDebit = TextEditingController();
  final TextEditingController noKredit = TextEditingController();
  final TextEditingController namaKredit = TextEditingController();

  TcodeLimit? get _terpilih {
    for (final t in tcodeList) {
      if (t.tcode == selectedTcode) return t;
    }
    return null;
  }

  void openTcode(TcodeLimit row) {
    selectedTcode = row.tcode;
    selectedTcodeController.text = row.tcode;
    ketTcode.text = row.keterangan;
    selectedJenisDebit = row.jenisDebit;
    noDebit.text = row.noDebit;
    namaDebit.text = row.namaDebit;
    selectedJenisKredit = row.jenisKredit;
    noKredit.text = row.noKredit;
    namaKredit.text = row.namaKredit;
    // Sudah dikonfigurasi: tampil dulu (read-only), ubah lewat tombol Ubah.
    isEditMode = !row.isConfigured;
    showDetail = true;
    notifyListeners();
  }

  void enableEdit() {
    isEditMode = true;
    notifyListeners();
  }

  Future<void> closeTcode() async {
    final row = _terpilih;
    if (row == null) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Tutup Konfigurasi'),
        content: Text('Konfigurasi TCODE ${row.tcode} (${row.keterangan}) akan dikosongkan dan statusnya menjadi N. Lanjutkan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Tutup'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    row.kosongkan();
    _resetForm();
    isEditMode = true;
    notifyListeners();
    if (context.mounted) informationDialog(context, 'Berhasil', 'Konfigurasi berhasil ditutup');
  }

  void _resetForm() {
    selectedJenisDebit = null;
    selectedJenisKredit = null;
    noDebit.clear();
    namaDebit.clear();
    noKredit.clear();
    namaKredit.clear();
  }

  void onJenisDebitChanged(String? val) {
    selectedJenisDebit = val;
    if (isNoRekDisabled(val)) {
      noDebit.clear();
      namaDebit.clear();
    }
    notifyListeners();
  }

  void onJenisKreditChanged(String? val) {
    selectedJenisKredit = val;
    if (isNoRekDisabled(val)) {
      noKredit.clear();
      namaKredit.clear();
    }
    notifyListeners();
  }

  Future<void> verifyDebit() => _verify(noDebit, namaDebit, 'debit');
  Future<void> verifyKredit() => _verify(noKredit, namaKredit, 'kredit');

  /// Cari nama GL dari master GL (kode harus sama persis).
  Future<void> _verify(TextEditingController noCtrl, TextEditingController namaCtrl, String sisi) async {
    final kode = noCtrl.text.trim();
    if (kode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Masukkan nomor rekening $sisi terlebih dahulu')));
      return;
    }
    isVerifying = true;
    namaCtrl.clear();
    notifyListeners();
    String pesan;
    var ketemu = false;
    try {
      final hasil = await SavingProductRepository.searchCoa(keyword: kode);
      final gl = hasil.where((e) => e.kodeCoa.trim() == kode).toList();
      if (gl.isNotEmpty) {
        namaCtrl.text = gl.first.namaCoa;
        ketemu = true;
        pesan = 'Rekening ditemukan:\n${gl.first.namaCoa}';
      } else {
        pesan = 'Rekening $sisi $kode tidak ditemukan di master GL';
      }
    } catch (e) {
      pesan = e.toString().replaceFirst('Exception: ', '');
    }
    isVerifying = false;
    notifyListeners();
    if (context.mounted) informationDialog(context, ketemu ? 'Berhasil' : 'Gagal', pesan);
  }

  String? validateJenisDebit(String? _) => isEditMode && (selectedJenisDebit ?? '').isEmpty ? 'Jenis Debit wajib dipilih' : null;

  String? validateJenisKredit(String? _) => isEditMode && (selectedJenisKredit ?? '').isEmpty ? 'Jenis Kredit wajib dipilih' : null;

  String? validateNoDebit(String? value) =>
      isEditMode && isNoRekRequired(selectedJenisDebit) && (value ?? '').trim().isEmpty ? 'No Rekening Debit wajib diisi untuk jenis GL' : null;

  String? validateNoKredit(String? value) =>
      isEditMode && isNoRekRequired(selectedJenisKredit) && (value ?? '').trim().isEmpty ? 'No Rekening Kredit wajib diisi untuk jenis GL' : null;

  bool _validateForm() {
    if (!(keyForm.currentState?.validate() ?? false)) return false;
    if (isNoRekRequired(selectedJenisDebit) && namaDebit.text.trim().isEmpty) {
      informationDialog(context, 'Gagal', 'Nama rekening Debit belum terisi.\nTekan tombol "Cari" untuk verifikasi nomor rekening terlebih dahulu.');
      return false;
    }
    if (isNoRekRequired(selectedJenisKredit) && namaKredit.text.trim().isEmpty) {
      informationDialog(context, 'Gagal', 'Nama rekening Kredit belum terisi.\nTekan tombol "Cari" untuk verifikasi nomor rekening terlebih dahulu.');
      return false;
    }
    return true;
  }

  void cancel() {
    showDetail = false;
    selectedTcode = null;
    selectedTcodeController.clear();
    ketTcode.clear();
    _resetForm();
    isEditMode = true;
    notifyListeners();
  }

  void submit() {
    final row = _terpilih;
    if (row == null) return;
    if (!isEditMode) {
      cancel();
      return;
    }
    if (!_validateForm()) return;
    row
      ..jenisDebit = selectedJenisDebit
      ..noDebit = noDebit.text.trim()
      ..namaDebit = namaDebit.text.trim()
      ..jenisKredit = selectedJenisKredit
      ..noKredit = noKredit.text.trim()
      ..namaKredit = namaKredit.text.trim();
    final tcode = row.tcode;
    cancel();
    informationDialog(context, 'Berhasil', 'Konfigurasi TCODE $tcode tersimpan (sementara, belum ke server)');
  }

  @override
  void dispose() {
    selectedTcodeController.dispose();
    ketTcode.dispose();
    noDebit.dispose();
    namaDebit.dispose();
    noKredit.dispose();
    namaKredit.dispose();
    super.dispose();
  }
}
