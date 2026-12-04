import 'package:cms_core/models/index.dart';
import 'package:cms_core/module/master/users/limit_transaksi_user_dialog.dart';
import 'package:cms_core/module/menu/menu_notifier.dart';
import 'package:cms_core/pref/pref.dart';
import 'package:cms_core/repository/ao_repository.dart';
import 'package:cms_core/repository/core_users_repository.dart';
import 'package:cms_core/repository/hris_repository.dart';
import 'package:cms_core/repository/limit_transaksi_repository.dart';
import 'package:cms_core/repository/saving_product_repository.dart';
import 'package:cms_core/utils/colors.dart';
import 'package:cms_core/utils/informationdialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final TextEditingController _search = TextEditingController();
  List<CoreUserModel> _users = [];
  CoreUserModel? _selected;
  bool _loading = true;
  bool _actionLoading = false;
  bool _currentIsSuperAdmin = false;
  bool _canCreate = false;
  bool _canUpdate = false;
  bool _canDelete = false;
  bool _canForceLogout = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final pref = Pref();
    _currentIsSuperAdmin = await pref.getIsSuperAdmin();
    final access = await pref.getCoreAccessList();
    CoreAccessModel? current;
    for (final item in access) {
      if (item.matchesRoute(MenuNotifier.routeUsers)) {
        current = item;
        break;
      }
    }
    _canCreate = _currentIsSuperAdmin || (current?.canCreate ?? false);
    _canUpdate = _currentIsSuperAdmin || (current?.canUpdate ?? false);
    _canDelete = _currentIsSuperAdmin || (current?.canDelete ?? false);
    _canForceLogout = _currentIsSuperAdmin || (current?.canForceLogout ?? false);
    await _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final list = await CoreUsersRepository.listUsers(keyword: _search.text);
      if (!mounted) return;
      setState(() {
        _users = list;
        if (_selected != null) {
          final found = list.where((e) => e.userid == _selected!.userid);
          _selected = found.isEmpty ? null : found.first;
        }
      });
    } catch (e) {
      if (mounted) informationDialog(context, 'Warning', e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({CoreUserModel? user}) async {
    if (user == null && !_canCreate) {
      informationDialog(context, 'Akses Ditolak', 'Anda tidak memiliki akses tambah user.');
      return;
    }
    if (user != null && !_canUpdate) {
      informationDialog(context, 'Akses Ditolak', 'Anda tidak memiliki akses update user.');
      return;
    }

    CoreUserModel detail = user ?? CoreUserModel.empty();
    if (user != null) {
      try {
        detail = await CoreUsersRepository.detailUser(user.userid);
      } catch (e) {
        if (mounted) informationDialog(context, 'Warning', e.toString());
        return;
      }
    }

    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UserFormDialog(
        user: detail,
        isEdit: user != null,
        currentIsSuperAdmin: _currentIsSuperAdmin,
        existingUsers: _users,
      ),
    );
    if (saved == true) await _loadUsers();
  }

  Future<bool> _confirm(String title, String message, String yesText) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(yesText)),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _setActive(bool active) async {
    final user = _selected;
    if (user == null) {
      informationDialog(context, 'Informasi', 'Pilih user terlebih dahulu.');
      return;
    }
    if (!_canDelete) {
      informationDialog(context, 'Akses Ditolak', 'Anda tidak memiliki akses mengaktifkan/nonaktifkan user.');
      return;
    }
    final ok = await _confirm(
      active ? 'Aktifkan user?' : 'Nonaktifkan user?',
      active ? 'User ${user.userid} akan diaktifkan kembali.' : 'User ${user.userid} akan dinonaktifkan dan session aktifnya ditutup.',
      active ? 'Aktifkan' : 'Nonaktifkan',
    );
    if (!ok) return;

    setState(() => _actionLoading = true);
    try {
      await CoreUsersRepository.setActive(user.userid, active);
      if (mounted) informationDialog(context, 'Informasi', active ? 'User berhasil diaktifkan.' : 'User berhasil dinonaktifkan.');
      await _loadUsers();
    } catch (e) {
      if (mounted) informationDialog(context, 'Warning', e.toString());
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _forceLogout() async {
    final user = _selected;
    if (user == null) {
      informationDialog(context, 'Informasi', 'Pilih user terlebih dahulu.');
      return;
    }
    if (!_canForceLogout) {
      informationDialog(context, 'Akses Ditolak', 'Anda tidak memiliki akses paksa logout user.');
      return;
    }
    final ok = await _confirm('Paksa logout?', 'Tutup semua session aktif milik ${user.userid}?', 'Logout');
    if (!ok) return;

    setState(() => _actionLoading = true);
    try {
      await CoreUsersRepository.forceLogout(user.userid);
      if (mounted) informationDialog(context, 'Informasi', 'Force logout berhasil.');
      await _loadUsers();
    } catch (e) {
      if (mounted) informationDialog(context, 'Warning', e.toString());
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _unlock() async {
    final user = _selected;
    if (user == null) {
      informationDialog(context, 'Informasi', 'Pilih user terlebih dahulu.');
      return;
    }
    if (!_canUpdate) {
      informationDialog(context, 'Akses Ditolak', 'Anda tidak memiliki akses unlock user.');
      return;
    }
    final ok = await _confirm('Buka lock user?', 'Reset counter salah password dan buka lock ${user.userid}?', 'Unlock');
    if (!ok) return;

    setState(() => _actionLoading = true);
    try {
      await CoreUsersRepository.unlock(user.userid);
      if (mounted) informationDialog(context, 'Informasi', 'User berhasil di-unlock.');
      await _loadUsers();
    } catch (e) {
      if (mounted) informationDialog(context, 'Warning', e.toString());
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Color _statusColor(CoreUserModel user) {
    if (!user.isActive) return Colors.red;
    if (user.isLocked) return Colors.orange;
    return Colors.green;
  }

  String _statusText(CoreUserModel user) {
    if (!user.isActive) return 'NONAKTIF';
    if (user.isLocked) return 'LOCKED';
    return 'AKTIF';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 86,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Login User', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('Kelola akun login CMS Core, status akun, session, dan super admin.', style: TextStyle(color: Colors.black54)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 280,
                  child: TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Cari userid / nama',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(icon: const Icon(Icons.refresh), onPressed: _loadUsers),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onSubmitted: (_) => _loadUsers(),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _canCreate ? () => _openForm() : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah User'),
                  style: ElevatedButton.styleFrom(backgroundColor: colorPrimary, foregroundColor: Colors.white),
                ),
              ],
            ),
          ),
          if (_actionLoading) const LinearProgressIndicator(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _selected == null
                                        ? 'Pilih user dari tabel untuk aksi cepat.'
                                        : 'Terpilih: ${_selected!.userid} - ${_selected!.namauser}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                _ActionButton(
                                    label: 'Update',
                                    icon: Icons.edit,
                                    enabled: _selected != null && _canUpdate,
                                    onTap: () => _openForm(user: _selected)),
                                const SizedBox(width: 8),
                                _ActionButton(
                                  label: _selected?.isActive == false ? 'Aktifkan' : 'Nonaktifkan',
                                  icon: _selected?.isActive == false ? Icons.check_circle : Icons.block,
                                  enabled: _selected != null && _canDelete,
                                  color: _selected?.isActive == false ? Colors.green : Colors.red,
                                  onTap: () => _setActive(!(_selected?.isActive ?? true)),
                                ),
                                const SizedBox(width: 8),
                                _ActionButton(
                                    label: 'Force Logout',
                                    icon: Icons.logout,
                                    enabled: _selected != null && _canForceLogout,
                                    color: Colors.orange,
                                    onTap: _forceLogout),
                                const SizedBox(width: 8),
                                _ActionButton(
                                    label: 'Unlock',
                                    icon: Icons.lock_open,
                                    enabled: _selected != null && _canUpdate,
                                    color: Colors.indigo,
                                    onTap: _unlock),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(
                            child: _users.isEmpty
                                ? const Center(child: Text('Data user masih kosong.'))
                                : Scrollbar(
                                    thumbVisibility: true,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: SingleChildScrollView(
                                        child: DataTable(
                                          showCheckboxColumn: false,
                                          headingRowColor: MaterialStateProperty.all(colorPrimary),
                                          columns: const [
                                            DataColumn(label: _HeaderText('User ID')),
                                            DataColumn(label: _HeaderText('Nama User')),
                                            DataColumn(label: _HeaderText('Kantor')),
                                            DataColumn(label: _HeaderText('BPR')),
                                            DataColumn(label: _HeaderText('Expired')),
                                            DataColumn(label: _HeaderText('Modul')),
                                            DataColumn(label: _HeaderText('Status')),
                                            DataColumn(label: _HeaderText('Super Admin')),
                                            DataColumn(label: _HeaderText('Salah Pass')),
                                            DataColumn(label: _HeaderText('Last Login')),
                                          ],
                                          rows: _users.map((user) {
                                            final selected = _selected?.userid == user.userid;
                                            return DataRow(
                                              selected: selected,
                                              onSelectChanged: (_) => setState(() => _selected = user),
                                              cells: [
                                                DataCell(Text(user.userid, style: const TextStyle(fontWeight: FontWeight.bold))),
                                                DataCell(SizedBox(width: 220, child: Text(user.namauser, overflow: TextOverflow.ellipsis))),
                                                DataCell(Text(user.kodeKantor)),
                                                DataCell(Text(user.bprId)),
                                                DataCell(Text(_formatDate(user.tglExpired))),
                                                DataCell(Text(user.isSuperAdmin ? 'Semua' : (user.modulAkses.isEmpty ? '-' : user.modulAkses.join(', ')))),
                                                DataCell(_StatusChip(label: _statusText(user), color: _statusColor(user))),
                                                DataCell(Icon(user.isSuperAdmin ? Icons.verified_user : Icons.person,
                                                    color: user.isSuperAdmin ? Colors.green : Colors.grey)),
                                                DataCell(Text(user.wrongPasswordCount.toString())),
                                                DataCell(Text(_formatDate(user.lastLoginAt))),
                                              ],
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String raw) {
    if (raw.trim().isEmpty || raw == '<nil>') return '-';
    try {
      return DateFormat('dd MMM yyyy HH:mm').format(DateTime.parse(raw.replaceFirst(' ', 'T')));
    } catch (_) {
      return raw;
    }
  }
}

class _UserFormDialog extends StatefulWidget {
  final CoreUserModel user;
  final bool isEdit;
  final bool currentIsSuperAdmin;
  final List<CoreUserModel> existingUsers;

  const _UserFormDialog({required this.user, required this.isEdit, required this.currentIsSuperAdmin, required this.existingUsers});

  @override
  State<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<_UserFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _userid;
  late final TextEditingController _nama;
  late final TextEditingController _password;
  late final TextEditingController _kodeKantor;
  late final TextEditingController _bprId;
  late final TextEditingController _tglExpired;
  late final TextEditingController _hrisEmployeeId;
  late final TextEditingController _hrisEmployeeNo;
  late final TextEditingController _noKaryawan;
  late final TextEditingController _departemen;
  final TextEditingController _employeeSearch = TextEditingController();

  bool _isActive = true;
  bool _isSuperAdmin = false;
  bool _obscure = true;
  bool _changePassword = false;
  bool _saving = false;
  bool _loadingEmployee = false;
  bool _loadingKantor = true;
  bool _renewingKodeKantor = false;

  // Modul aplikasi yang boleh diakses user. Kode sama dengan kolom modul di master menu.
  static const List<MapEntry<String, String>> _modulOptions = [
    MapEntry('CMS', 'CMS Core'),
    MapEntry('CSO', 'CSO'),
    MapEntry('BO', 'Back Office'),
    MapEntry('TELLER', 'Teller'),
  ];
  final Set<String> _moduls = {};
  final TextEditingController _sbbKasTeller = TextEditingController();
  String _sbbKasTellerKode = '';
  String _sbbKasTellerNama = '';
  final TextEditingController _noHpTeller = TextEditingController();
  List<AoModel> _aoOptions = [];
  bool _loadingAo = true;
  String _kodeAo = '';
  String _namaAo = '';
  bool _aksesBedaKantor = false;
  bool _hakOtorisasi = false;
  // Limit per TCODE, diisi di langkah 2. Wajib untuk modul BO/Teller.
  List<UserLimitTransaksi> _limitTransaksi = [];
  List<SetupLimitRow>? _tcodeAktif;
  String? _tcodeAktifError;
  int _step = 0;
  final _limitEditor = GlobalKey<LimitTransaksiEditorState>();
  int _limitDipilih = 0;
  bool _limitAdaError = false;

  List<KantorModel> _kantorOptions = [];
  List<HrisEmployeeModel> _employeeResults = [];
  HrisEmployeeModel? _selectedEmployee;

  String _currentBprId = '';
  String? _kantorError;
  String? _employeeError;

  bool get _formUnlocked => widget.isEdit || _selectedEmployee != null;

  @override
  void initState() {
    super.initState();
    _userid = TextEditingController(text: widget.user.userid);
    _nama = TextEditingController(text: widget.user.namauser);
    _password = TextEditingController();
    _kodeKantor = TextEditingController(text: widget.user.kodeKantor);
    _bprId = TextEditingController(text: widget.user.bprId);
    _tglExpired = TextEditingController(text: _dateOnly(widget.user.tglExpired));
    _hrisEmployeeId = TextEditingController(text: widget.user.hrisEmployeeId);
    _hrisEmployeeNo = TextEditingController(text: widget.user.hrisEmployeeNo);
    _noKaryawan = TextEditingController(text: widget.user.noKaryawan.isNotEmpty ? widget.user.noKaryawan : widget.user.hrisEmployeeNo);
    _departemen = TextEditingController(text: widget.user.departemen);
    _isActive = widget.user.isActive;
    _isSuperAdmin = widget.user.isSuperAdmin;
    final u = widget.user;
    _moduls.addAll(u.modulAkses);
    _sbbKasTellerKode = u.sbbKasTeller;
    _sbbKasTellerNama = u.namaSbbKasTeller;
    _sbbKasTeller.text = _sbbText(_sbbKasTellerKode, _sbbKasTellerNama);
    _noHpTeller.text = u.noHpTeller;
    _kodeAo = u.kodeAo;
    _namaAo = u.namaAo;
    _aksesBedaKantor = u.aksesBedaKantor;
    _hakOtorisasi = u.hakOtorisasi;
    _limitTransaksi = List.of(u.limitTransaksi)..sort((a, b) => a.tcode.compareTo(b.tcode));
    _initBprAndKantor();
    _loadAo();
    _loadTcodeAktif();
  }

  String _sbbText(String kode, String nama) {
    if (kode.trim().isEmpty) return '';
    return nama.trim().isEmpty ? kode.trim() : '${kode.trim()} - ${nama.trim()}';
  }

  Future<void> _loadAo() async {
    try {
      final rows = await AoRepository.list(limit: 500);
      if (!mounted) return;
      setState(() => _aoOptions = rows.where((e) => e.statusData.toUpperCase() != 'D').toList());
    } catch (_) {
      // Daftar AO gagal dimuat: kode AO yang tersimpan tetap ditampilkan.
    } finally {
      if (mounted) setState(() => _loadingAo = false);
    }
  }

  Future<void> _initBprAndKantor() async {
    setState(() {
      _loadingKantor = true;
      _kantorError = null;
    });

    try {
      final loginUser = await Pref().getUsers();
      final loginBprId = loginUser.kodePt.trim();
      _currentBprId = widget.user.bprId.trim().isNotEmpty
          ? widget.user.bprId.trim()
          : loginBprId.isNotEmpty
              ? loginBprId
              : '609999';
      _bprId.text = _currentBprId;

      final offices = await HrisRepository.listKantor(bprId: _currentBprId);
      if (!mounted) return;
      setState(() {
        _kantorOptions = offices;
        if (_kodeKantor.text.trim().isEmpty && offices.isNotEmpty) {
          final defaultOffice = offices.where((e) => e.kodeKantor == loginUser.kodeKantor).toList();
          _kodeKantor.text = defaultOffice.isNotEmpty ? defaultOffice.first.kodeKantor : offices.first.kodeKantor;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _kantorError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingKantor = false);
    }
  }

  @override
  void dispose() {
    _userid.dispose();
    _nama.dispose();
    _password.dispose();
    _kodeKantor.dispose();
    _bprId.dispose();
    _tglExpired.dispose();
    _hrisEmployeeId.dispose();
    _hrisEmployeeNo.dispose();
    _noKaryawan.dispose();
    _departemen.dispose();
    _employeeSearch.dispose();
    _sbbKasTeller.dispose();
    _noHpTeller.dispose();
    super.dispose();
  }

  Future<void> _searchEmployee() async {
    final keyword = _employeeSearch.text.trim();
    if (keyword.length < 2) {
      setState(() {
        _employeeResults = [];
        _employeeError = 'Masukkan minimal 2 karakter nama / employee no / no HP.';
        _selectedEmployee = null;
        _hrisEmployeeId.clear();
        _hrisEmployeeNo.clear();
      });
      return;
    }

    setState(() {
      _loadingEmployee = true;
      _employeeError = null;
      _employeeResults = [];
      _selectedEmployee = null;
      _hrisEmployeeId.clear();
      _hrisEmployeeNo.clear();
    });

    try {
      final rows = await HrisRepository.searchEmployee(bprId: _currentBprId, search: keyword);
      if (!mounted) return;
      setState(() {
        _employeeResults = rows;
        _employeeError = rows.isEmpty ? 'Employee tidak ditemukan di HRIS. User baru belum bisa dibuat.' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _employeeError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingEmployee = false);
    }
  }

  Future<CoreUserModel?> _findUserUsingEmployee(HrisEmployeeModel employee) async {
    CoreUserModel? fromList = _matchUserUsingEmployee(widget.existingUsers, employee);
    if (fromList != null) return fromList;

    final query = employee.employeeNo.trim().isNotEmpty ? employee.employeeNo.trim() : employee.name.trim();
    if (query.length < 2) return null;

    try {
      final rows = await CoreUsersRepository.listUsers(keyword: query);
      return _matchUserUsingEmployee(rows, employee);
    } catch (_) {
      return null;
    }
  }

  CoreUserModel? _matchUserUsingEmployee(List<CoreUserModel> users, HrisEmployeeModel employee) {
    final employeeId = employee.id.trim().toUpperCase();
    final employeeNo = employee.employeeNo.trim().toUpperCase();
    final employeeName = employee.name.trim().toUpperCase();
    final employeeOffice = employee.officeCode.trim().toUpperCase();

    for (final user in users) {
      if (widget.isEdit && user.userid.trim().toUpperCase() == widget.user.userid.trim().toUpperCase()) continue;

      final userHrisId = user.hrisEmployeeId.trim().toUpperCase();
      final userEmployeeNo = user.hrisEmployeeNo.trim().toUpperCase();
      final userId = user.userid.trim().toUpperCase();
      final userName = user.namauser.trim().toUpperCase();
      final userOffice = user.kodeKantor.trim().toUpperCase();

      if (employeeId.isNotEmpty && userHrisId.isNotEmpty && userHrisId == employeeId) return user;
      if (employeeNo.isNotEmpty && userEmployeeNo.isNotEmpty && userEmployeeNo == employeeNo) return user;
      if (employeeNo.isNotEmpty && userId == employeeNo) return user;
      if (employeeName.isNotEmpty && employeeOffice.isNotEmpty && userName == employeeName && userOffice == employeeOffice) return user;
    }
    return null;
  }

  Future<void> _selectEmployee(HrisEmployeeModel employee) async {
    setState(() => _loadingEmployee = true);
    final usedBy = await _findUserUsingEmployee(employee);
    if (!mounted) return;
    if (usedBy != null) {
      setState(() {
        _loadingEmployee = false;
        _selectedEmployee = null;
        _hrisEmployeeId.clear();
        _hrisEmployeeNo.clear();
        _employeeError = 'Employee ${employee.employeeNo} - ${employee.name} sudah digunakan oleh user ${usedBy.userid}. Tidak boleh membuat login user ganda untuk employee yang sama.';
      });
      return;
    }

    setState(() {
      _loadingEmployee = false;
      _selectedEmployee = employee;
      _employeeError = null;
      _hrisEmployeeId.text = employee.id.trim();
      _hrisEmployeeNo.text = employee.employeeNo.trim();
      _nama.text = employee.name.trim().toUpperCase();
      _noKaryawan.text = employee.employeeNo.trim();
      _departemen.text = employee.department.trim();
      // User ID sengaja tidak diisi otomatis: admin membuatnya sendiri.
      if (employee.officeCode.trim().isNotEmpty) {
        _kodeKantor.text = employee.officeCode.trim();
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    DateTime initial = now;
    try {
      if (_tglExpired.text.trim().isNotEmpty) {
        initial = DateTime.parse(_tglExpired.text.trim());
      }
    } catch (_) {}
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) {
      _tglExpired.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  /// Validasi langkah 1 (akun & akses).
  Future<bool> _validasiAkun() async {
    if (!widget.isEdit && _selectedEmployee == null) {
      informationDialog(context, 'Warning', 'Cari dan pilih employee HRIS terlebih dahulu sebelum membuat user login.');
      return false;
    }
    if (!widget.isEdit && (_hrisEmployeeId.text.trim().isEmpty || _nama.text.trim().isEmpty)) {
      informationDialog(context, 'Warning', 'Employee ID dan Nama User wajib terisi dari hasil inquiry HRIS.');
      return false;
    }
    if (!widget.isEdit && _selectedEmployee != null) {
      final usedBy = await _findUserUsingEmployee(_selectedEmployee!);
      if (!mounted) return false;
      if (usedBy != null) {
        informationDialog(
            context, 'Warning', 'Employee ini sudah digunakan oleh user ${usedBy.userid}. Tidak boleh membuat login user ganda untuk employee yang sama.');
        return false;
      }
    }
    if (!(_form.currentState?.validate() ?? false)) return false;
    if (!_isSuperAdmin && _moduls.isEmpty) {
      informationDialog(context, 'Warning', 'Pilih minimal satu modul yang bisa diakses.');
      return false;
    }
    if (_moduls.contains('TELLER') && _sbbKasTellerKode.trim().isEmpty) {
      informationDialog(context, 'Warning', 'No SBB kas teller wajib diisi untuk modul Teller.');
      return false;
    }
    return true;
  }

  /// Langkah 1 -> langkah 2 (limit) untuk BO/Teller.
  Future<void> _lanjut() async {
    if (await _validasiAkun() && mounted) setState(() => _step = 1);
  }

  Future<void> _save() async {
    if (_limitWajib && _step == 0) return _lanjut();
    if (_limitWajib) {
      final editor = _limitEditor.currentState;
      if (editor == null) return;
      final limits = editor.ambil();
      if (limits == null) return;
      if (limits.isEmpty) {
        informationDialog(context, 'Warning', 'Centang minimal satu transaksi untuk user Back Office/Teller.');
        return;
      }
      _limitTransaksi = limits;
    }
    // Isian langkah 1 tetap dicek ulang sebelum simpan.
    if (!await _validasiAkun()) {
      if (mounted) setState(() => _step = 0);
      return;
    }
    final employeeNameForSave = _nama.text.trim();
    setState(() => _saving = true);
    try {
      await CoreUsersRepository.saveUser(
        userid: _userid.text,
        password: _password.text,
        namauser: employeeNameForSave,
        kodeKantor: _kodeKantor.text.trim().split(' - ').first.trim(),
        bprId: _bprId.text.trim().isNotEmpty ? _bprId.text : _currentBprId,
        tglExpired: _tglExpired.text,
        isActive: _isActive,
        changePassword: !widget.isEdit || _changePassword,
        isSuperAdmin: _isSuperAdmin,
        // Akses menu diatur di User Access. Modul yang dicabut ikut membuang aksesnya di server.
        profile: {
          'no_karyawan': _noKaryawan.text.trim(),
          'departemen': _departemen.text.trim(),
          'modul_akses': _modulOptions.map((e) => e.key).where(_moduls.contains).toList(),
          'sbb_kas_teller': _moduls.contains('TELLER') ? _sbbKasTellerKode : '',
          'nama_sbb_kas_teller': _moduls.contains('TELLER') ? _sbbKasTellerNama : '',
          'no_hp_teller': _moduls.contains('TELLER') ? _noHpTeller.text.trim() : '',
          'kode_ao': _kodeAo,
          'nama_ao': _namaAo,
          'akses_beda_kantor': _aksesBedaKantor,
          'hak_otorisasi': _hakOtorisasi,
          'limit_transaksi': _limitWajib ? _limitTransaksi.map((e) => e.toJson()).toList() : [],
        },
        hrisEmployeeId: _hrisEmployeeId.text,
        hrisEmployeeNo: _hrisEmployeeNo.text,
        hrisEmployeeName: employeeNameForSave,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) informationDialog(context, 'Warning', e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Penanda di dalam field, hanya setelah karyawan HRIS dipilih dan nilainya kosong.
  Widget? _hrisEmptyHint(TextEditingController controller) {
    if (_selectedEmployee == null || controller.text.trim().isNotEmpty) return null;
    return Center(
      widthFactor: 1,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Text('Kosong di HRIS', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ),
    );
  }

  InputDecoration _formDecoration(
    String label, {
    String? helperText,
    Widget? suffixIcon,
    bool readOnly = false,
    bool enabled = true,
  }) {
    final locked = readOnly || !enabled;
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      helperMaxLines: 2,
      helperStyle: const TextStyle(fontSize: 11),
      suffixIcon: suffixIcon,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      filled: true,
      fillColor: locked ? const Color(0xFFF1F5F9) : Colors.white,
    );
  }

  Widget _sectionTitle(String title, [String? note]) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
          if (note != null) ...[
            const SizedBox(width: 10),
            Expanded(child: Text(note, style: TextStyle(fontSize: 12, color: Colors.grey.shade600), overflow: TextOverflow.ellipsis)),
          ],
        ],
      ),
    );
  }

  Widget _row(List<Widget> children) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: children[i]),
        ],
      ],
    );
  }

  Widget _check(String label, bool value, ValueChanged<bool>? onChanged, {String? tooltip}) {
    final enabled = onChanged != null;
    final box = InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: enabled ? () => onChanged(!value) : null,
      child: Padding(
        padding: const EdgeInsets.only(right: 10, top: 4, bottom: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Checkbox(
                value: value,
                onChanged: enabled ? (v) => onChanged(v ?? false) : null,
                activeColor: colorPrimary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 13.5, color: enabled ? Colors.black87 : Colors.black38)),
          ],
        ),
      ),
    );
    return tooltip == null ? box : Tooltip(message: tooltip, child: box);
  }

  // Locked sections stay visible but faded until an HRIS employee is chosen.
  Widget _lockable(Widget child) {
    return IgnorePointer(
      ignoring: !_formUnlocked,
      child: Opacity(opacity: _formUnlocked ? 1 : 0.45, child: child),
    );
  }

  Widget _employeeSection() {
    if (widget.isEdit) return const SizedBox.shrink();

    if (_selectedEmployee != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${_selectedEmployee!.title}   •   Kantor ${_selectedEmployee!.officeText}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                _selectedEmployee = null;
                _hrisEmployeeId.clear();
                _hrisEmployeeNo.clear();
              }),
              child: const Text('Ganti'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _employeeSearch,
                textInputAction: TextInputAction.search,
                decoration: _formDecoration('Nama / employee no / no HP', suffixIcon: const Icon(Icons.search, size: 20)),
                onSubmitted: (_) => _searchEmployee(),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: _loadingEmployee ? null : _searchEmployee,
                style: ElevatedButton.styleFrom(backgroundColor: colorPrimary, foregroundColor: Colors.white),
                child: _loadingEmployee
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Cari'),
              ),
            ),
          ],
        ),
        if (_employeeError != null) ...[
          const SizedBox(height: 6),
          Text(_employeeError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
        ],
        if (_employeeResults.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8), color: Colors.white),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _employeeResults.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final employee = _employeeResults[i];
                return ListTile(
                  dense: true,
                  leading: Icon(Icons.person_outline, color: colorPrimary),
                  title: Text(employee.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Kantor ${employee.officeText}'),
                  trailing: const Text('Pilih'),
                  onTap: () => _selectEmployee(employee),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _renewKodeKantorFromHris() async {
    if (_selectedEmployee != null && _selectedEmployee!.officeCode.trim().isNotEmpty) {
      setState(() => _kodeKantor.text = _selectedEmployee!.officeCode.trim());
      informationDialog(context, 'Informasi', 'Kode kantor diperbarui dari employee HRIS yang dipilih.');
      return;
    }

    final query = _hrisEmployeeNo.text.trim().isNotEmpty ? _hrisEmployeeNo.text.trim() : _userid.text.trim();
    if (query.length < 2) {
      informationDialog(context, 'Warning', 'User ID / Employee No minimal 2 karakter untuk renew kode kantor dari HRIS.');
      return;
    }

    setState(() => _renewingKodeKantor = true);
    try {
      final rows = await HrisRepository.searchEmployee(bprId: _currentBprId, search: query);
      HrisEmployeeModel? selected;
      for (final row in rows) {
        final userId = _userid.text.trim().toUpperCase();
        if (row.employeeNo.trim().toUpperCase() == userId || row.id.trim().toUpperCase() == _hrisEmployeeId.text.trim().toUpperCase()) {
          selected = row;
          break;
        }
      }
      selected ??= rows.isNotEmpty ? rows.first : null;

      if (selected == null || selected.officeCode.trim().isEmpty) {
        informationDialog(context, 'Warning', 'Kode kantor tidak ditemukan dari HRIS untuk user ini.');
        return;
      }

      setState(() {
        _selectedEmployee = selected;
        _hrisEmployeeId.text = selected!.id.trim();
        _hrisEmployeeNo.text = selected.employeeNo.trim();
        _kodeKantor.text = selected.officeCode.trim();
        _noKaryawan.text = selected.employeeNo.trim();
        _departemen.text = selected.department.trim();
      });
      informationDialog(context, 'Informasi', 'Data HRIS diperbarui: kantor ${selected.officeText}, no karyawan dan departemen ikut diambil. Klik Simpan untuk menyimpan.');
    } catch (e) {
      informationDialog(context, 'Warning', e.toString());
    } finally {
      if (mounted) setState(() => _renewingKodeKantor = false);
    }
  }

  Widget _kantorDropdown() {
    return TextFormField(
      controller: _kodeKantor,
      readOnly: true,
      decoration: _formDecoration(
        'Kode Kantor',
        readOnly: true,
        enabled: _formUnlocked,
        suffixIcon: IconButton(
          tooltip: 'Ambil ulang kode kantor, no karyawan, dan departemen dari HRIS',
          onPressed: _formUnlocked && !_renewingKodeKantor ? _renewKodeKantorFromHris : null,
          icon: _renewingKodeKantor
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh, size: 20),
        ),
      ),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Kode kantor wajib terisi dari HRIS' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.88;
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 860, maxHeight: maxHeight),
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
                        Row(
                          children: [
                            Text(widget.isEdit ? 'Ubah Login User' : 'Tambah Login User', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            if (_limitWajib) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: const Color(0xffEEF2F0), borderRadius: BorderRadius.circular(10)),
                                child: Text('Langkah ${_step + 1} dari 2',
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xff5F6B66))),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _step == 1
                              ? 'Limit transaksi ${_userid.text.trim().toUpperCase()} · centang transaksi yang boleh dipakai, lalu isi nominalnya.'
                              : widget.isEdit
                                  ? '${widget.user.userid} - ${widget.user.namauser}'
                                  : 'Pilih karyawan HRIS, lalu isi akun dan aksesnya.',
                          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: _saving ? null : () => Navigator.pop(context, false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Kedua langkah tetap hidup (Offstage) supaya isian tidak hilang saat bolak-balik.
            Flexible(
              child: Stack(
                children: [
                  Offstage(
                    offstage: _step != 0,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!widget.isEdit) ...[
                              _sectionTitle('Karyawan', 'User baru harus terdaftar di HRIS.'),
                              _employeeSection(),
                            ],
                            _lockable(_accountSection()),
                            _lockable(_accessSection()),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Offstage(offstage: _step != 1, child: _limitStep()),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
              child: Row(
                children: [
                  Expanded(child: _footerInfo()),
                  if (_step == 1)
                    TextButton.icon(
                      onPressed: _saving ? null : () => setState(() => _step = 0),
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Kembali'),
                    )
                  else
                    TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('Batal')),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 130,
                    height: 40,
                    child: ElevatedButton(
                      onPressed: _saving || !_formUnlocked || (_step == 1 && !_limitSiap) ? null : _save,
                      style: ElevatedButton.styleFrom(backgroundColor: colorPrimary, foregroundColor: Colors.white),
                      child: _saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : _limitWajib && _step == 0
                              ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Text('Lanjut'),
                                  SizedBox(width: 6),
                                  Icon(Icons.arrow_forward, size: 18),
                                ])
                              : const Text('Simpan'),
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

  Widget _accountSection() {
    final passwordEnabled = _formUnlocked && (!widget.isEdit || _changePassword);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('Akun'),
        _row([
          TextFormField(
            controller: _userid,
            readOnly: widget.isEdit,
            textCapitalization: TextCapitalization.characters,
            decoration: _formDecoration(
              'User ID Login',
              readOnly: widget.isEdit,
              helperText: widget.isEdit ? null : 'Buat sendiri, dipakai untuk login. Tidak bisa diubah setelah disimpan.',
            ),
            validator: (v) => (v ?? '').trim().isEmpty ? 'User ID wajib diisi' : null,
          ),
          TextFormField(
            controller: _nama,
            readOnly: !widget.isEdit,
            textCapitalization: TextCapitalization.characters,
            decoration: _formDecoration('Nama User', readOnly: !widget.isEdit),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Nama user wajib diisi' : null,
          ),
        ]),
        const SizedBox(height: 12),
        _row([
          TextFormField(
            controller: _noKaryawan,
            readOnly: true,
            decoration: _formDecoration('No. Karyawan', readOnly: true, suffixIcon: _hrisEmptyHint(_noKaryawan)),
          ),
          TextFormField(
            controller: _departemen,
            readOnly: true,
            decoration: _formDecoration('Departemen', readOnly: true, suffixIcon: _hrisEmptyHint(_departemen)),
          ),
        ]),
        const SizedBox(height: 12),
        _row([
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                enabled: passwordEnabled,
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: const <String>[],
                decoration: _formDecoration(
                  widget.isEdit ? 'Password baru' : 'Password',
                  enabled: passwordEnabled,
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) {
                  if (!widget.isEdit && (v ?? '').trim().isEmpty) return 'Password wajib diisi';
                  if (widget.isEdit && _changePassword && (v ?? '').trim().isEmpty) return 'Password baru wajib diisi';
                  return null;
                },
              ),
              if (widget.isEdit)
                _check('Ubah password', _changePassword, (v) => setState(() {
                      _changePassword = v;
                      if (!v) _password.clear();
                    })),
            ],
          ),
          TextFormField(
            controller: _tglExpired,
            readOnly: true,
            onTap: _pickDate,
            decoration: _formDecoration('Tanggal Expired', readOnly: true, suffixIcon: const Icon(Icons.calendar_month, size: 20)),
          ),
        ]),
        const SizedBox(height: 12),
        _row([
          _kantorDropdown(),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!widget.isEdit) _check('User aktif', _isActive, (v) => setState(() => _isActive = v)),
              _check('Super admin', _isSuperAdmin, widget.currentIsSuperAdmin ? (v) => setState(() => _isSuperAdmin = v) : null,
                  tooltip: 'Dapat semua modul dan menu, serta bisa menyalakan/mematikan CMS Core.'),
              if (widget.isEdit)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Status aktif diubah lewat tombol di daftar user.', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                ),
            ],
          ),
        ]),
      ],
    );
  }

  Widget _accessSection() {
    final teller = _moduls.contains('TELLER');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('Akses', _isSuperAdmin ? 'Super admin otomatis bisa masuk semua modul.' : 'Menu per modul diatur di User Access.'),
        Row(
          children: [
            SizedBox(width: 110, child: Text('Modul', style: TextStyle(fontSize: 13, color: Colors.grey.shade700))),
            Expanded(
              child: Wrap(
                children: _modulOptions
                    .map((m) => _check(m.value, _moduls.contains(m.key), (v) => setState(() => v ? _moduls.add(m.key) : _moduls.remove(m.key))))
                    .toList(),
              ),
            ),
          ],
        ),
        if (teller) ...[
          const SizedBox(height: 10),
          _row([
            TextFormField(
              controller: _sbbKasTeller,
              readOnly: true,
              onTap: _pickSbbKasTeller,
              decoration: _formDecoration('No SBB Kas Teller *', readOnly: true,
                  suffixIcon: IconButton(icon: const Icon(Icons.search, size: 20), onPressed: _pickSbbKasTeller)),
              validator: (_) => teller && _sbbKasTellerKode.trim().isEmpty ? 'Wajib diisi untuk modul Teller' : null,
            ),
            TextFormField(
              controller: _noHpTeller,
              keyboardType: TextInputType.phone,
              decoration: _formDecoration('No HP Teller (opsional)'),
            ),
          ]),
        ],
        const SizedBox(height: 12),
        _row([
          _aoDropdown(),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _check('Akses beda kantor', _aksesBedaKantor, (v) => setState(() => _aksesBedaKantor = v),
                  tooltip: 'Boleh bertransaksi untuk rekening/data kantor lain.'),
              _check('Hak otorisasi', _hakOtorisasi, (v) => setState(() => _hakOtorisasi = v),
                  tooltip: 'Boleh mengotorisasi transaksi user lain.'),
            ],
          ),
        ]),
      ],
    );
  }

  Future<void> _pickSbbKasTeller() async {
    final search = TextEditingController();
    Future<List<CoreCoaModel>> future = SavingProductRepository.searchCoa();
    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Cari SBB Kas Teller'),
          content: SizedBox(
            width: 600,
            height: 480,
            child: Column(
              children: [
                TextField(
                  controller: search,
                  autofocus: true,
                  decoration: _formDecoration('Kode / Nama SBB', suffixIcon: const Icon(Icons.search)),
                  onSubmitted: (_) => setDialogState(() => future = SavingProductRepository.searchCoa(keyword: search.text.trim())),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<CoreCoaModel>>(
                    future: future,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (snapshot.hasError) return Center(child: Text(snapshot.error.toString()));
                      final rows = snapshot.data ?? [];
                      if (rows.isEmpty) return const Center(child: Text('SBB tidak ditemukan.'));
                      return ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final coa = rows[i];
                          return ListTile(
                            dense: true,
                            title: Text('${coa.kodeCoa} - ${coa.namaCoa}'),
                            subtitle: Text('${coa.tipeCoaText} • ${coa.levelCoaText}'),
                            onTap: () {
                              setState(() {
                                _sbbKasTellerKode = coa.kodeCoa;
                                _sbbKasTellerNama = coa.namaCoa;
                                _sbbKasTeller.text = _sbbText(coa.kodeCoa, coa.namaCoa);
                              });
                              Navigator.pop(dialogContext);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Tutup'))],
        ),
      ),
    );
    search.dispose();
  }

  Widget _aoDropdown() {
    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: '', child: Text('- Tidak ada -')),
      ..._aoOptions.map((ao) => DropdownMenuItem(value: ao.kodeAo, child: Text('${ao.kodeAo} - ${ao.namaAo}', overflow: TextOverflow.ellipsis))),
    ];
    // A saved code no longer in the AO list is still shown.
    if (_kodeAo.isNotEmpty && !_aoOptions.any((ao) => ao.kodeAo == _kodeAo)) {
      items.add(DropdownMenuItem(value: _kodeAo, child: Text(_sbbText(_kodeAo, _namaAo))));
    }
    return DropdownButtonFormField<String>(
      value: _kodeAo,
      isExpanded: true,
      items: items,
      onChanged: _loadingAo
          ? null
          : (v) => setState(() {
                _kodeAo = v ?? '';
                final match = _aoOptions.where((ao) => ao.kodeAo == _kodeAo);
                _namaAo = match.isEmpty ? '' : match.first.namaAo;
              }),
      decoration: _formDecoration(_loadingAo ? 'Kode AO (memuat...)' : 'Kode AO'),
    );
  }

  bool get _limitWajib => _moduls.contains('BO') || _moduls.contains('TELLER');

  /// TCODE aktif dari Setup Limit Transaksi. Limit untuk TCODE yang sudah
  /// tidak aktif dibuang dari form (server menolaknya).
  Future<void> _loadTcodeAktif() async {
    setState(() => _tcodeAktifError = null);
    try {
      final rows = await LimitTransaksiRepository.tcodeAktif();
      if (!mounted) return;
      final aktif = {for (final r in rows) r.tcode};
      setState(() {
        _tcodeAktif = rows;
        _limitTransaksi = _limitTransaksi.where((l) => aktif.contains(l.tcode)).toList();
        _limitDipilih = _limitTransaksi.length;
      });
    } catch (e) {
      if (mounted) setState(() => _tcodeAktifError = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// Langkah 2 bisa disimpan bila daftar TCODE aktif sudah dimuat dan tidak kosong.
  bool get _limitSiap => _tcodeAktif != null && _tcodeAktif!.isNotEmpty;

  Widget _limitStep() {
    final aktif = _tcodeAktif;
    if (aktif == null || aktif.isEmpty) {
      final error = _tcodeAktifError;
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error == null && aktif == null) ...[
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(height: 12),
            ],
            Text(
              error ??
                  (aktif == null
                      ? 'Memuat transaksi aktif...'
                      : 'Belum ada transaksi aktif. Aktifkan dulu di menu Setup Limit Transaksi, lalu buka form ini lagi.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: error != null ? const Color(0xffB42318) : Colors.grey.shade700),
            ),
            if (error != null) TextButton(onPressed: _loadTcodeAktif, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    return LimitTransaksiEditor(
      key: _limitEditor,
      current: _limitTransaksi,
      aktif: aktif,
      onChanged: (dipilih, adaError) => setState(() {
        _limitDipilih = dipilih;
        _limitAdaError = adaError;
      }),
    );
  }

  Widget _footerInfo() {
    String teks = '';
    var merah = false;
    if (!_formUnlocked) {
      teks = 'Pilih karyawan dulu untuk mengisi form.';
    } else if (_step == 0 && _limitWajib) {
      teks = 'Berikutnya: limit transaksi Back Office/Teller.';
    } else if (_step == 1 && _limitSiap) {
      merah = _limitAdaError;
      teks = _limitAdaError ? 'Perbaiki isian yang ditandai merah.' : '$_limitDipilih dari ${_tcodeAktif!.length} transaksi dipilih';
    }
    return Text(teks, style: TextStyle(fontSize: 12.5, color: merah ? const Color(0xffB42318) : Colors.grey.shade600));
  }

  String _dateOnly(String raw) {
    if (raw.trim().isEmpty || raw == '<nil>') return '';
    try {
      return DateFormat('yyyy-MM-dd').format(DateTime.parse(raw.replaceFirst(' ', 'T')));
    } catch (_) {
      if (raw.length >= 10) return raw.substring(0, 10);
      return raw;
    }
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.label, required this.icon, required this.enabled, required this.onTap, this.color = colorPrimary});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
    );
  }
}

class _HeaderText extends StatelessWidget {
  final String text;
  const _HeaderText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold));
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(99), border: Border.all(color: color)),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}
