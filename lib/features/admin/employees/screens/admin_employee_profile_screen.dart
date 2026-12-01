import 'package:flutter/material.dart';

import '../models/admin_employee_access.dart';
import '../models/admin_employee_model.dart';
import '../models/admin_employee_profile_models.dart';
import '../services/admin_employee_profile_service.dart';
import '../widgets/admin_employee_theme.dart';
import '../widgets/admin_profile_attendance_tab.dart';
import '../widgets/admin_profile_common.dart';
import '../widgets/admin_profile_expenses_tab.dart';
import '../widgets/admin_profile_header_card.dart';
import '../widgets/admin_profile_leave_tab.dart';
import '../widgets/admin_profile_overview_tab.dart';
import '../widgets/admin_profile_personal_tab.dart';
import '../widgets/admin_profile_salary_tab.dart';
import '../widgets/admin_profile_stat_cards.dart';
import '../widgets/admin_profile_tab_bar.dart';

/// Full employee profile (opened from the person icon in the directory).
/// Tabs: Overview | Attendance & Logs | Personal | Leave | Salary | Expenses
///
/// PERMISSION: [access] locks the tabs this role may not open (Attendance,
/// Leave, Salary, Expenses). A locked tab shows a "no access" panel instead
/// of the data. With full access it behaves exactly as before.
///
/// PHONE (below 800 px): its own design - orange profile banner, one
/// "This month" card and chip tabs. Web / tablet keep the old widgets.
class AdminEmployeeProfileScreen extends StatefulWidget {
  final AdminEmployeeModel employee;

  /// true = shown inside the dashboard (sidebar + top bar stay visible), so no
  /// Scaffold / own top bar. [onBack] is called by "← All Employees".
  final bool embedded;
  final VoidCallback? onBack;

  /// PERMISSION: what the logged-in person may see.
  final AdminEmployeeAccess access;

  const AdminEmployeeProfileScreen({
    super.key,
    required this.employee,
    this.embedded = false,
    this.onBack,
    this.access = AdminEmployeeAccess.full,
  });

  static Future<void> open(
      BuildContext context,
      AdminEmployeeModel employee, {
        AdminEmployeeAccess access = AdminEmployeeAccess.full,
      }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminEmployeeProfileScreen(employee: employee, access: access),
      ),
    );
  }

  @override
  State<AdminEmployeeProfileScreen> createState() => _AdminEmployeeProfileScreenState();
}

class _AdminEmployeeProfileScreenState extends State<AdminEmployeeProfileScreen> {
  final AdminEmployeeProfileService _service = AdminEmployeeProfileService();

  AdminEmployeeAccess get _access => widget.access;

  /// Phone only: the tab content (the old widgets) is drawn a little smaller.
  /// 1.0 = normal. Try 0.85 for smaller or 0.95 for bigger.
  static const double _phoneTextScale = 0.9;

  /// Same order as the switch in _tabBody.
  static const List<String> _tabNames = [
    'Overview',
    'Attendance & Logs',
    'Personal',
    'Leave',
    'Salary',
    'Expenses',
  ];

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  int _tab = 0;
  int _reloadKey = 0;

  bool _loadingTop = true;
  AdminAttendanceSummary _summary = const AdminAttendanceSummary();
  AdminProfileExtra _extra = const AdminProfileExtra();

  @override
  void initState() {
    super.initState();
    _loadTop();
  }

  Future<T?> _safe<T>(Future<T> f) async {
    try {
      return await f;
    } catch (_) {
      return null;
    }
  }

  /// Summary (stat cards + overview) and company info for the current month.
  Future<void> _loadTop() async {
    setState(() => _loadingTop = true);
    final now = DateTime.now();
    final id = widget.employee.id;

    final results = await Future.wait([
      _safe(_service.getAttendanceSummary(id, now.month, now.year)),
      _safe(_service.getExtra(id)),
    ]);

    if (!mounted) return;
    setState(() {
      _summary = (results[0] as AdminAttendanceSummary?) ?? const AdminAttendanceSummary();
      _extra = (results[1] as AdminProfileExtra?) ?? const AdminProfileExtra();
      _loadingTop = false;
    });
  }

  void _refresh() {
    setState(() => _reloadKey++);
    _loadTop();
  }

  // ------------------------------------------------------------
  // build
  // ------------------------------------------------------------

  void _back() {
    if (widget.embedded) {
      widget.onBack?.call();
    } else {
      Navigator.of(context).pop();
    }
  }

  /// "← All Employees" + refresh (inside the dashboard).
  Widget _backRow(bool wide) {
    return Row(
      children: [
        TextButton.icon(
          onPressed: _back,
          style: TextButton.styleFrom(
            foregroundColor: AdminEmpColors.muted,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: Text(
            'All Employees',
            style: TextStyle(
              fontSize: wide ? 15 : 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Spacer(),
        // inside the dashboard the top bar has no refresh for this page
        if (widget.embedded)
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: _loadingTop
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AdminEmpColors.primary),
            )
                : const Icon(Icons.refresh_rounded),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final wide = media.size.width >= 800;

    final Widget scroll;

    if (wide) {
      // ---------- web / tablet: unchanged ----------
      const pad = 30.0;
      scroll = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(pad, 18, pad, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _backRow(true),
            const SizedBox(height: 10),
            AdminProfileHeaderCard(employee: widget.employee, extra: _extra),
            const SizedBox(height: 24),
            AdminProfileStatCards(summary: _summary),
            const SizedBox(height: 26),
            AdminProfileTabBar(
              selectedIndex: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 16),
            KeyedSubtree(
              key: ValueKey('$_tab-$_reloadKey'),
              child: _tabBody(),
            ),
          ],
        ),
      );
    } else {
      // ---------- phone: new design ----------
      scroll = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _backRow(false),
            const SizedBox(height: 4),
            _phoneHero(),
            const SizedBox(height: 12),
            _phoneMonthCard(),
            const SizedBox(height: 14),
            _phoneTabs(),
            const SizedBox(height: 12),
            // the old tab widgets, drawn a little smaller
            MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(_phoneTextScale)),
              child: KeyedSubtree(
                key: ValueKey('$_tab-$_reloadKey'),
                child: _tabBody(),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.embedded) {
      return Container(color: AdminEmpColors.bg, child: scroll);
    }

    return Scaffold(
      backgroundColor: AdminEmpColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(wide),
            Expanded(child: scroll),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // PHONE DESIGN
  // ------------------------------------------------------------

  /// Reads a number from the summary / extra models. Several common field
  /// names are tried; null = none of them exists.
  num? _firstNum(List<dynamic Function()> getters) {
    for (final g in getters) {
      try {
        final v = g();
        if (v is num) return v;
        if (v is String) {
          final p = num.tryParse(v);
          if (p != null) return p;
        }
      } catch (_) {}
    }
    return null;
  }

  String? _firstText(List<dynamic Function()> getters) {
    for (final g in getters) {
      try {
        final v = g();
        if (v == null) continue;
        final t = v.toString().trim();
        if (t.isNotEmpty && t != 'null') return t;
      } catch (_) {}
    }
    return null;
  }

  String _countText(num? v) {
    if (v == null) return '—';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  }

  /// Orange banner: avatar, name, code · department, status, company / email.
  Widget _phoneHero() {
    final dynamic e = widget.employee;
    final dynamic x = _extra;

    final name = '${widget.employee.name}'.trim();
    final initials = _firstText([() => e.initials]) ?? (name.isEmpty ? '?' : name[0].toUpperCase());

    final parts = <String>[];
    final code = _firstText([() => e.employeeCode]);
    final designation = _firstText([() => e.designation]);
    final department = _firstText([() => e.department]);
    if (code != null) parts.add(code);
    if (designation != null) parts.add(designation);
    if (department != null) parts.add(department);

    final status = _firstText([() => e.status]);
    final company = _firstText([() => x.companyName, () => x.company, () => x.companyTitle]);
    final email = _firstText([() => x.email, () => x.userEmail, () => e.email]);

    Widget chip(IconData icon, String text) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF7A1A), Color(0xFFE0501E)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x33E96832), blurRadius: 14, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE0501E),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    if (parts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        parts.join('  •  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (status != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFE0501E),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (company != null || email != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (company != null) chip(Icons.business_rounded, company),
                if (email != null) chip(Icons.email_outlined, email),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// One card: month name, total hours and 4 small day counters.
  Widget _phoneMonthCard() {
    final dynamic s = _summary;
    final now = DateTime.now();

    final present = _firstNum([() => s.presentDays, () => s.present, () => s.presentCount]);
    final late = _firstNum([() => s.lateDays, () => s.late, () => s.lateArrivals, () => s.lateCount]);
    final half = _firstNum([() => s.halfDays, () => s.halfDay, () => s.halfDayCount]);
    final absent = _firstNum([() => s.absentDays, () => s.absent, () => s.absences, () => s.absentCount]);
    final hours = _firstNum([
          () => s.totalWorkHours,
          () => s.totalHours,
          () => s.workHours,
          () => (s.totalWorkSeconds as num) / 3600,
    ]);

    Widget tile(String label, num? value, Color fg, Color bg) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                _countText(value),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fg.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminEmpColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month_rounded, size: 17, color: AdminEmpColors.primary),
              const SizedBox(width: 7),
              Text(
                'This month  ·  ${_months[now.month - 1]} ${now.year}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AdminEmpColors.text,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AdminEmpColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule_rounded, size: 13, color: AdminEmpColors.primary),
                    const SizedBox(width: 5),
                    Text(
                      '${_countText(hours)} hrs',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AdminEmpColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              tile('Present', present, const Color(0xFF15803D), const Color(0xFFE9F8EF)),
              const SizedBox(width: 8),
              tile('Late', late, const Color(0xFFB45309), const Color(0xFFFFF4E0)),
              const SizedBox(width: 8),
              tile('Half', half, const Color(0xFF1D4ED8), const Color(0xFFE9F0FF)),
              const SizedBox(width: 8),
              tile('Absent', absent, const Color(0xFFC62828), const Color(0xFFFDECEC)),
            ],
          ),
        ],
      ),
    );
  }

  /// Swipeable chip tabs.
  Widget _phoneTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _tabNames.length; i++)
            Padding(
              padding: EdgeInsets.only(right: i == _tabNames.length - 1 ? 0 : 8),
              child: GestureDetector(
                onTap: () => setState(() => _tab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: _tab == i ? AdminEmpColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _tab == i ? AdminEmpColors.primary : AdminEmpColors.border,
                    ),
                  ),
                  child: Text(
                    _tabNames[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _tab == i ? Colors.white : AdminEmpColors.text,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _topBar(bool wide) {
    final now = DateTime.now();

    return Container(
      height: 60,
      padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEDEFF3))),
      ),
      child: Row(
        children: [
          if (!wide)
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          if (wide)
            const Text(
              'Company Admin',
              style: TextStyle(fontSize: 15.5, color: AdminEmpColors.muted),
            ),
          if (wide)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text('/', style: TextStyle(fontSize: 15.5, color: AdminEmpColors.muted)),
            ),
          Expanded(
            child: Text(
              widget.employee.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AdminEmpColors.text,
              ),
            ),
          ),
          if (wide) ...[
            Text(
              adminEmpFormatDate(now),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AdminEmpColors.text),
            ),
            const SizedBox(width: 12),
          ],
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: _loadingTop
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AdminEmpColors.primary),
            )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  /// PERMISSION: shown in place of a tab this role may not open.
  Widget _locked(String what) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminEmpColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AdminEmpColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.lock_outline_rounded, color: AdminEmpColors.primary, size: 28),
          ),
          const SizedBox(height: 14),
          const Text(
            'No access',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AdminEmpColors.text),
          ),
          const SizedBox(height: 6),
          Text(
            'Your role does not have permission to view $what information.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AdminEmpColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _tabBody() {
    switch (_tab) {
      case 1:
        if (!_access.canSeeAttendance) return _locked('attendance');
        return AdminProfileAttendanceTab(employee: widget.employee, service: _service);
      case 2:
        return AdminProfilePersonalTab(employee: widget.employee);
      case 3:
        if (!_access.canSeeLeaves) return _locked('leave');
        return AdminProfileLeaveTab(employee: widget.employee, service: _service);
      case 4:
        if (!_access.canSeeSalary) return _locked('salary');
        return AdminProfileSalaryTab(employee: widget.employee, service: _service);
      case 5:
        if (!_access.canSeeExpenses) return _locked('expense');
        return AdminProfileExpensesTab(employee: widget.employee, service: _service);
      default:
        return AdminProfileOverviewTab(
          employee: widget.employee,
          summary: _summary,
          extra: _extra,
        );
    }
  }
}