import 'package:cms_core/network/network.dart';
import 'package:cms_core/repository/SetupRepository.dart';

/// Satu TCODE di Setup Limit Transaksi. Daftar TCODE berasal dari Setup
/// Transaksi Dashboard Core (status aktif). Batas minimal/maksimal berlaku
/// untuk semua user; null berarti belum diatur.
class SetupLimitRow {
  final String tcode;
  final String keterangan;
  final double? minNominal;
  final double? maxNominal;

  const SetupLimitRow({required this.tcode, required this.keterangan, this.minNominal, this.maxNominal});

  bool get diatur => minNominal != null && maxNominal != null;

  factory SetupLimitRow.fromJson(Map<String, dynamic> j) {
    double? angka(String k) {
      final v = j[k];
      if (v == null) return null;
      return v is num ? v.toDouble() : double.tryParse(v.toString());
    }

    return SetupLimitRow(
      tcode: (j['tcode'] ?? '').toString(),
      keterangan: (j['keterangan'] ?? '').toString(),
      minNominal: angka('min_nominal'),
      maxNominal: angka('max_nominal'),
    );
  }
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

  /// Semua TCODE aktif beserta batasnya, untuk menu Setup Limit Transaksi.
  static Future<List<SetupLimitRow>> list() async {
    final v = await Setuprepository.fetch(NetworkURL.setupLimitTransaksi('list'), {});
    if (!_sukses(v)) throw Exception(_pesan(v, 'Setup limit transaksi gagal dimuat.'));
    return _rows(v);
  }

  /// TCODE yang sudah punya batas, untuk langkah limit di form user (hak kelola user cukup).
  static Future<List<SetupLimitRow>> tcodeAktif() async {
    final v = await Setuprepository.fetch(NetworkURL.usersLimitTcode(), {});
    if (!_sukses(v)) throw Exception(_pesan(v, 'Daftar TCODE aktif gagal dimuat.'));
    return _rows(v).where((r) => r.diatur).toList();
  }

  static Future<void> save({required String tcode, required double minNominal, required double maxNominal}) async {
    final v = await Setuprepository.fetch(
      NetworkURL.setupLimitTransaksi('save'),
      {'tcode': tcode, 'min_nominal': minNominal, 'max_nominal': maxNominal},
    );
    if (!_sukses(v)) throw Exception(_pesan(v, 'Batas limit gagal disimpan.'));
  }

  static Future<void> delete(String tcode) async {
    final v = await Setuprepository.fetch(NetworkURL.setupLimitTransaksi('delete'), {'tcode': tcode});
    if (!_sukses(v)) throw Exception(_pesan(v, 'Batas limit gagal dihapus.'));
  }
}
