import 'package:flutter/material.dart';

import '../../../../core/storage/secure_storage.dart'; // TODO: fix path if different
import '../models/admin_employee_access.dart';
import '../models/admin_employee_model.dart';
import 'admin_employee_profile_screen.dart';
import '../services/admin_csv_download.dart';
import '../services/admin_employee_csv_service.dart';
import '../services/admin_employee_service.dart';
import '../widgets/admin_access_dialog.dart';
import '../widgets/admin_add_employee_dialog.dart';
import '../widgets/admin_bulk_import_dialog.dart';
import '../widgets/admin_employee_card.dart';
import '../widgets/admin_employee_tab_bar.dart';
import '../widgets/admin_employee_table.dart';
import '../widgets/admin_employee_theme.dart';
import '../widgets/admin_salary_dialog.dart';

/// Employee Directory: Active / Archive tabs + Add Employee dialog.
/// Use `embedded: true` when it is shown inside the dashboard shell.
///
/// PERMISSION: [access] decides which buttons / actions / columns / profile
/// tabs this role gets. The default is full access (the old behaviour).
class AdminEmployeesScreen extends StatefulWidget {
  final bool embedded;

  /// Opens this employee's profile right away (used by the dashboard overview).
  final AdminEmployeeModel? initialProfile;

  /// PERMISSION: what the logged-in person may do here.
  final AdminEmployeeAccess access;

  const AdminEmployeesScreen({
    super.key,
    this.embedded = false,
    this.initialProfile,
    this.access = AdminEmployeeAccess.full,
  });

  @override
  State<AdminEmployeesScreen> createState() => _AdminEmployeesScreenState();
}

class _AdminEmployeesScreenState extends State<AdminEmployeesScreen> {
  final AdminEmployeeService _service = AdminEmployeeService();

  AdminEmployeeAccess get _access => widget.access;

  /// Below this width the phone layout is used (header, buttons card and
  /// one card per employee, all separate).
  static const double _phoneBreakpoint = 700;

  int _tab = 0; // 0 = Active, 1 = Archive
  bool _loading = true;
  String? _error;

  List<AdminEmployeeModel> _active = [];
  List<AdminEmployeeModel> _archived = [];
  List<String> _departments = AdminEmployeeService.fallbackDepartments;
  String _companyId = '';

  /// Profile shown inside this screen (so the dashboard sidebar stays visible).
  AdminEmployeeModel? _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _load();
  }

  /// PERMISSION: if the allowed actions change, load again (salary is only
  /// fetched when this role may see it).
  @override
  void didUpdateWidget(covariant AdminEmployeesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.access != widget.access) _load(silent: true);
  }

  // ------------------------------------------------------------
  // data
  // ------------------------------------------------------------

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      if (_companyId.isEmpty) {
        _companyId = (await SecureStorage.getCompanyId()) ?? '';
      }

      // PERMISSION: salary is only fetched for roles that may see it
      final seeSalary = _access.canSeeSalary && _companyId.isNotEmpty;

      final Future<Map<String, double>> salaryFuture = seeSalary
          ? _service.getSalaryMap(_companyId)
          : Future.value(<String, double>{});
      final Future<List<String>> departmentsFuture = _companyId.isNotEmpty
          ? _service.getDepartments(_companyId)
          : Future.value(_departments);

      final results = await Future.wait<Object>([
        _service.getActiveEmployees(),
        _service.getArchivedEmployees(),
        salaryFuture,
        departmentsFuture,
      ]);

      var active = results[0] as List<AdminEmployeeModel>;
      var archived = results[1] as List<AdminEmployeeModel>;
      final salary = results[2] as Map<String, double>;
      _departments = results[3] as List<String>;

      if (seeSalary) {
        active = active.map((e) => e.copyWith(baseSalary: salary[e.id])).toList();
        archived = archived.map((e) => e.copyWith(baseSalary: salary[e.id])).toList();
      }

      if (!mounted) return;
      setState(() {
        _active = active;
        _archived = archived;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // ------------------------------------------------------------
  // actions
  // ------------------------------------------------------------

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AdminEmpColors.danger : AdminEmpColors.text,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openAdd() async {
    if (!_access.canCreate) return; // PERMISSION
    final created = await AdminAddEmployeeDialog.show(
      context,
      service: _service,
      departments: _departments,
    );
    if (created == true) {
      _toast('Employee added successfully');
      _load(silent: true);
    }
  }

  /// Next number for the AUTO CODE column (highest EMP-xxxx in use + 1).
  int _nextCodeNumber() {
    var max = 0;
    for (final e in [..._active, ..._archived]) {
      final m = RegExp(r'(\d+)\s*$').firstMatch(e.employeeCode);
      final n = m == null ? 0 : int.tryParse(m.group(1)!) ?? 0;
      if (n > max) max = n;
    }
    return max + 1;
  }

  Future<void> _openBulkImport() async {
    if (!_access.canCreate) return; // PERMISSION
    final imported = await AdminBulkImportDialog.show(
      context,
      service: _service,
      departments: _departments,
      nextCodeNumber: _nextCodeNumber(),
    );
    if (imported == true) _load(silent: true);
  }

  Future<void> _exportCsv() async {
    if (_active.isEmpty) {
      _toast('No employees to export', error: true);
      return;
    }
    try {
      final csv = AdminEmployeeCsvService.build(_active);
      final downloaded = await adminSaveCsv(AdminEmployeeCsvService.fileName(), csv);
      if (!mounted) return;
      _toast(downloaded
          ? 'Employee directory exported'
          : 'CSV copied to clipboard (paste it into Excel / Sheets)');
    } catch (e) {
      if (!mounted) return;
      _toast('Export failed: $e', error: true);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    bool danger = true,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44),
              backgroundColor: danger ? AdminEmpColors.danger : AdminEmpColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<void> Function() job, String successMsg) async {
    try {
      await job();
      if (!mounted) return;
      _toast(successMsg);
      _load(silent: true);
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _archive(AdminEmployeeModel e) async {
    if (!_access.canDelete) return; // PERMISSION
    final ok = await _confirm(
      title: 'Archive employee?',
      message: '${e.name} will be moved to the Archive tab. You can restore later.',
      action: 'Archive',
    );
    if (ok) _run(() => _service.archiveEmployee(e.id), 'Employee archived');
  }

  Future<void> _restore(AdminEmployeeModel e) async {
    if (!_access.canDelete) return; // PERMISSION
    final ok = await _confirm(
      title: 'Restore employee?',
      message: '${e.name} will become active again.',
      action: 'Restore',
      danger: false,
    );
    if (ok) _run(() => _service.restoreEmployee(e.id), 'Employee restored');
  }

  Future<void> _deleteForever(AdminEmployeeModel e) async {
    if (!_access.canDelete) return; // PERMISSION
    final ok = await _confirm(
      title: 'Delete permanently?',
      message: '${e.name} and all related data will be deleted. This cannot be undone.',
      action: 'Delete',
    );
    if (ok) _run(() => _service.deletePermanently(e.id), 'Employee deleted permanently');
  }

  Future<void> _openAccess(AdminEmployeeModel e) async {
    if (!_access.canEdit) return; // PERMISSION
    final saved = await AdminAccessDialog.show(context, service: _service, employee: e);
    if (saved == true) {
      if (!mounted) return;
      _toast('Access & credentials updated');
      _load(silent: true);
    }
  }

  Future<void> _openSalary(AdminEmployeeModel e) async {
    if (!_access.canManageSalary) return; // PERMISSION
    final saved = await AdminSalaryDialog.show(context, service: _service, employee: e);
    if (saved == true) {
      if (!mounted) return;
      _toast('Salary saved');
      _load(silent: true);
    }
  }

  // Next steps (not built yet).
  Future<void> _openProfile(AdminEmployeeModel e) async {
    if (widget.embedded) {
      // stay inside the dashboard: sidebar + top bar remain visible
      setState(() => _profile = e);
      return;
    }
    await AdminEmployeeProfileScreen.open(context, e, access: _access);
    if (mounted) _load(silent: true);
  }

  void _closeProfile() {
    setState(() => _profile = null);
    _load(silent: true);
  }

  // ------------------------------------------------------------
  // build
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile != null) {
      // phone / browser back button returns to the list, not out of the dashboard
      return PopScope(
        canPop: false,
        onPopInvoked: (didPop) {
          if (!didPop) _closeProfile();
        },
        child: AdminEmployeeProfileScreen(
          key: ValueKey(profile.id),
          employee: profile,
          embedded: true,
          onBack: _closeProfile,
          access: _access, // PERMISSION
        ),
      );
    }

    final body = LayoutBuilder(
      builder: (context, c) {
        final phone = c.maxWidth < _phoneBreakpoint;
        final archived = _tab == 1;
        final list = archived ? _archived : _active;

        final tabBar = AdminEmployeeTabBar(
          selectedIndex: _tab,
          activeCount: _active.length,
          archiveCount: _archived.length,
          onChanged: (i) => setState(() => _tab = i),
        );

        return Container(
          color: AdminEmpColors.bg,
          child: RefreshIndicator(
            color: AdminEmpColors.primary,
            onRefresh: () => _load(silent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(phone ? 14 : 20),
              children: phone
                  ? [
                tabBar,
                const SizedBox(height: 18),
                ..._phoneContent(archived, list),
              ]
                  : [
                tabBar,
                const SizedBox(height: 16),
                _panel(),
              ],
            ),
          ),
        );
      },
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AdminEmpColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AdminEmpColors.text,
        elevation: 0,
        title: const Text('Employee Directory', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: body,
    );
  }

  // ------------------------------------------------------------
  // PHONE layout:  buttons card  /  one card per employee
  // ------------------------------------------------------------

  List<Widget> _phoneContent(bool archived, List<AdminEmployeeModel> list) {
    final state = _stateOrNull(archived, list);

    return [
      if (!archived) ...[
        _phoneActions(),
        const SizedBox(height: 16),
      ],
      if (state != null)
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminEmpColors.border),
          ),
          child: state,
        )
      else
        for (final e in list) _phoneEmployeeCard(e, archived),
    ];
  }

  /// Buttons in their own card.
  /// PERMISSION: Add Employee and Bulk Import need create rights.
  Widget _phoneActions() {
    OutlinedButton outlined(String label, IconData icon, VoidCallback onTap) =>
        OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 17),
          label: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            foregroundColor: AdminEmpColors.text,
            side: const BorderSide(color: AdminEmpColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminEmpColors.border),
      ),
      child: _access.canCreate
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _openAdd,
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: const Text(
              'Add Employee',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 48),
              backgroundColor: AdminEmpColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: outlined('Export CSV', Icons.file_download_outlined, _exportCsv),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: outlined('Bulk Import', Icons.upload_file_outlined, _openBulkImport),
              ),
            ],
          ),
        ],
      )
          : outlined('Export CSV', Icons.file_download_outlined, _exportCsv),
    );
  }

  /// Indian grouping: 200000 -> ₹2,00,000
  String _rupees(num value) {
    final n = value.round();
    final s = n.abs().toString();

    String out;
    if (s.length <= 3) {
      out = s;
    } else {
      final last3 = s.substring(s.length - 3);
      var rest = s.substring(0, s.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      out = '${parts.join(',')},$last3';
    }
    return '${n < 0 ? '-' : ''}₹$out';
  }

  /// One employee = one card. The name can use 2 lines (never cut with "...").
  Widget _phoneEmployeeCard(AdminEmployeeModel e, bool archived) {
    final dynamic salary = e.baseSalary;
    final showSalary = _access.canSeeSalary && salary is num;

    final info = <String>[];
    if (e.employeeCode.trim().isNotEmpty) info.add(e.employeeCode.trim());
    if (e.department.trim().isNotEmpty) info.add(e.department.trim());

    final statusFg = archived ? const Color(0xFF6B7280) : AdminEmpColors.primary;
    final statusBg = archived ? const Color(0xFFF1F2F4) : AdminEmpColors.primarySoft;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminEmpColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- top: avatar, name + code, menu ----
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: AdminEmpColors.primarySoft,
                child: Text(
                  e.initials,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AdminEmpColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AdminEmpColors.text,
                        ),
                      ),
                      if (info.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          info.join('  •  '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AdminEmpColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _phoneMenu(e, archived),
            ],
          ),

          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFEDEFF3)),
          const SizedBox(height: 10),

          // ---- bottom: status + salary ----
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: statusFg, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        archived ? 'archived' : 'active',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusFg,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (showSalary) ...[
                  const Text(
                    'Salary  ',
                    style: TextStyle(fontSize: 12, color: AdminEmpColors.muted),
                  ),
                  Text(
                    _rupees(salary),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AdminEmpColors.text,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Three-dot menu (opens next to the dots).
  /// PERMISSION: items only appear for roles that may use them.
  Widget _phoneMenu(AdminEmployeeModel e, bool archived) {
    PopupMenuItem<String> item(String value, IconData icon, String label,
        {bool danger = false}) {
      final color = danger ? AdminEmpColors.danger : AdminEmpColors.text;
      return PopupMenuItem<String>(
        value: value,
        height: 46,
        child: Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(),
      icon: const Icon(Icons.more_vert, size: 21, color: AdminEmpColors.muted),
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      offset: const Offset(0, 36),
      onSelected: (v) {
        switch (v) {
          case 'profile':
            _openProfile(e);
            break;
          case 'access':
            _openAccess(e);
            break;
          case 'salary':
            _openSalary(e);
            break;
          case 'archive':
            _archive(e);
            break;
          case 'restore':
            _restore(e);
            break;
          case 'delete':
            _deleteForever(e);
            break;
        }
      },
      itemBuilder: (_) => [
        item('profile', Icons.person_outline_rounded, 'View profile'),
        if (!archived && _access.canEdit)
          item('access', Icons.lock_outline_rounded, 'Access & credentials'),
        if (!archived && _access.canManageSalary)
          item('salary', Icons.currency_rupee_rounded, 'Set salary'),
        if (archived && _access.canDelete)
          item('restore', Icons.restore_rounded, 'Restore'),
        if (_access.canDelete) const PopupMenuDivider(height: 1),
        if (!archived && _access.canDelete)
          item('archive', Icons.delete_outline_rounded, 'Archive', danger: true),
        if (archived && _access.canDelete)
          item('delete', Icons.delete_forever_outlined, 'Delete permanently',
              danger: true),
      ],
    );
  }

  // ------------------------------------------------------------
  // WEB / TABLET layout (unchanged)
  // ------------------------------------------------------------

  Widget _panel() {
    final archived = _tab == 1;
    final list = archived ? _archived : _active;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminEmpColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: _panelHeader(archived, list.length),
          ),
          _panelBody(archived, list),
        ],
      ),
    );
  }

  Widget _panelHeader(bool archived, int count) {
    final title = Text(
      archived ? 'Archived Employees ($count)' : 'Employees ($count)',
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AdminEmpColors.text),
    );

    if (archived) return title;

    // ------------------------------------------------------------
    // Horizontal Buttons (Export CSV / Bulk Import / + Add Employee)
    // PERMISSION: Bulk Import and Add Employee need create rights.
    // ------------------------------------------------------------
    final exportButton = OutlinedButton(
      onPressed: _exportCsv,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        foregroundColor: AdminEmpColors.text,
        side: const BorderSide(color: AdminEmpColors.border),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: const Text(
        'Export CSV',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    );

    // view-only: just the Export CSV button
    if (!_access.canCreate) {
      final single = SizedBox(width: 140, child: exportButton);
      return LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 14),
                single,
              ],
            );
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, single],
          );
        },
      );
    }

    final actions = Row(
      children: [
        Expanded(child: exportButton),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: _openBulkImport,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              foregroundColor: AdminEmpColors.text,
              side: const BorderSide(color: AdminEmpColors.border),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text(
              'Bulk Import',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton(
            onPressed: _openAdd,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              backgroundColor: AdminEmpColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text(
              '+ Add Employee',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              const SizedBox(height: 14),
              actions,
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            title,
            const SizedBox(width: 16),
            Expanded(child: actions),
          ],
        );
      },
    );
  }

  /// Loading / error / empty block. null = there is a list to show.
  Widget? _stateOrNull(bool archived, List<AdminEmployeeModel> list) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: AdminEmpColors.primary)),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.error_outline, color: AdminEmpColors.danger, size: 36),
              const SizedBox(height: 10),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AdminEmpColors.muted)),
              const SizedBox(height: 14),
              OutlinedButton(onPressed: _load, style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (list.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            archived ? 'No archived employees found.' : 'No employees found.',
            style: const TextStyle(color: AdminEmpColors.muted, fontSize: 15),
          ),
        ),
      );
    }

    return null;
  }

  Widget _panelBody(bool archived, List<AdminEmployeeModel> list) {
    final state = _stateOrNull(archived, list);
    if (state != null) return state;

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 980;

        if (wide) {
          return AdminEmployeeTable(
            employees: list,
            archived: archived,
            access: _access,
            onAccess: _openAccess,
            onSalary: _openSalary,
            onProfile: _openProfile,
            onArchive: _archive,
            onRestore: _restore,
            onDeleteForever: _deleteForever,
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Column(
            children: [
              for (final e in list)
                AdminEmployeeCard(
                  employee: e,
                  archived: archived,
                  access: _access,
                  onAccess: () => _openAccess(e),
                  onSalary: () => _openSalary(e),
                  onProfile: () => _openProfile(e),
                  onArchive: () => _archive(e),
                  onRestore: () => _restore(e),
                  onDeleteForever: () => _deleteForever(e),
                ),
            ],
          ),
        );
      },
    );
  }
}