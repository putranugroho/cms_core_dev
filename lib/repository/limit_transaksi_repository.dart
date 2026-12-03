import 'package:cms_core/network/network.dart';
import 'package:cms_core/repository/SetupRepository.dart';

/// Satu baris Setup Limit Transaksi (tabel setup_limit_transaksi di middleware).
/// TCODE yang punya baris = aktif.
class SetupLimitRow {
  final String tcode;
  final String keterangan;
  final String jenisDebit;
  final String noDebit;
  final String namaDebit;
  final String jenisKredit;
  final String noKredit;
  final String namaKredit;

  const SetupLimitRow({
    required this.tcode,
    required this.keterangan,
    required this.jenisDebit,
    required this.noDebit,
    required this.namaDebit,
    required this.jenisKredit,
    required this.noKredit,
    required this.namaKredit,
  });

  factory SetupLimitRow.fromJson(Map<String, dynamic> j) {
    String s(String k) => (j[k] ?? '').toString();
    return SetupLimitRow(
      tcode: s('tcode'),
      keterangan: s('keterangan'),
      jenisDebit: s('jenis_debit'),
      noDebit: s('no_debit'),
      namaDebit: s('nama_debit'),
      jenisKredit: s('jenis_kredit'),
      noKredit: s('no_kredit'),
      namaKredit: s('nama_kredit'),
    );
  }

  Map<String, dynamic> toJson() => {
        'tcode': tcode,
        'keterangan': keterangan,
        'jenis_debit': jenisDebit,
        'no_debit': noDebit,
        'nama_debit': namaDebit,
        'jenis_kredit': jenisKredit,
        'no_kredit': noKredit,
        'nama_kredit': namaKredit,
      };
}

class LimitTransaksiRepository {
  static bool _sukses(dynamic v) => v is Map && (v['code'] ?? '').toString() == '000';

  static String _pesan(dynamic v, String cadangan) => v is Map && (v['message'] ?? '').toString().isNotEmpty ? v['message'].toString() : cadangan;

  static List<SetupLimitRow> _rows(dynamic v) {
    final data = v is Map ? v['data'] : null;
    if (data is! List) return [];
    return data.whereType<Map>().map((e) => SetupLimitRow.fromJson(Map<String, dynamic>.from(e))).toList()
      ..sort((a, b) => a.tcode.compareTo(b.tcode));
  }

  /// Daftar setup untuk menu Setup Limit Transaksi.
  static Future<List<SetupLimitRow>> list() async {
    final v = await Setuprepository.fetch(NetworkURL.setupLimitTransaksi('list'), {});
    if (!_sukses(v)) throw Exception(_pesan(v, 'Setup limit transaksi gagal dimuat.'));
    return _rows(v);
  }

  /// TCODE aktif untuk popup limit di form user (hak kelola user cukup).
  static Future<List<SetupLimitRow>> tcodeAktif() async {
    final v = await Setuprepository.fetch(NetworkURL.usersLimitTcode(), {});
    if (!_sukses(v)) throw Exception(_pesan(v, 'Daftar TCODE aktif gagal dimuat.'));
    return _rows(v);
  }

  static Future<void> save(SetupLimitRow row) async {
    final v = await Setuprepository.fetch(NetworkURL.setupLimitTransaksi('save'), row.toJson());
    if (!_sukses(v)) throw Exception(_pesan(v, 'Pengaturan gagal disimpan.'));
  }

  static Future<void> delete(String tcode) async {
    final v = await Setuprepository.fetch(NetworkURL.setupLimitTransaksi('delete'), {'tcode': tcode});
    if (!_sukses(v)) throw Exception(_pesan(v, 'Pengaturan gagal dihapus.'));
  }
}
