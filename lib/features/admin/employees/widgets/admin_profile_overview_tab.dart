// import 'package:flutter/material.dart';
//
// import '../models/admin_employee_model.dart';
// import '../models/admin_employee_profile_models.dart';
// import 'admin_employee_theme.dart';
// import 'admin_profile_metrics_card.dart';
// import 'admin_profile_common.dart';
//
// /// "Attendance & Work Hours Metrics" + "Account & Company Info".
// class AdminProfileOverviewTab extends StatelessWidget {
//   final AdminEmployeeModel employee;
//   final AdminAttendanceSummary summary;
//   final AdminProfileExtra extra;
//
//   const AdminProfileOverviewTab({
//     super.key,
//     required this.employee,
//     required this.summary,
//     required this.extra,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final mobile = MediaQuery.of(context).size.width < 600;
//
//     return Column(
//       children: [
//         AdminProfileMetricsCard(summary: summary),
//         SizedBox(height: mobile ? 14 : 28),
//         _accountInfo(mobile),
//       ],
//     );
//   }
//
//   // ------------------------------------------------------------
//   // account & company info
//   // ------------------------------------------------------------
//
//   Widget _accountInfo(bool mobile) {
//     final e = employee;
//     final status = e.status.isEmpty ? '—' : adminProfTitle(e.status);
//
//     final items = [
//       ('EMAIL', adminProfOrDash(e.email)),
//       ('PHONE', adminProfOrDash(e.phone)),
//       ('ACCOUNT STATUS', status),
//       ('LAST LOGIN', adminProfDateTime(extra.lastLogin)),
//       ('COMPANY', adminProfOrDash(extra.companyName)),
//       ('COMPANY TIMEZONE', adminProfOrDash(extra.timezone)),
//     ];
//
//     return AdminProfileCard(
//       padding: mobile
//           ? const EdgeInsets.fromLTRB(16, 16, 16, 6)
//           : const EdgeInsets.fromLTRB(32, 28, 32, 32),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const AdminProfileSectionTitle('Account & Company Info'),
//           SizedBox(height: mobile ? 12 : 26),
//           const Divider(height: 1, color: Color(0xFFEDEFF3)),
//           SizedBox(height: mobile ? 2 : 22),
//           if (mobile) _mobileRows(items) else AdminInfoGrid(items: items),
//         ],
//       ),
//     );
//   }
//
//   /// Phone: label on the left, value on the right.
//   Widget _mobileRows(List<(String, String)> items) {
//     return Column(
//       children: [
//         for (var i = 0; i < items.length; i++) ...[
//           Padding(
//             padding: const EdgeInsets.symmetric(vertical: 11),
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Expanded(
//                   flex: 4,
//                   child: Text(
//                     items[i].$1,
//                     style: const TextStyle(
//                       fontSize: 11,
//                       fontWeight: FontWeight.w700,
//                       letterSpacing: 0.5,
//                       color: AdminEmpColors.muted,
//                     ),
//                   ),
//                 ),
//                 Expanded(
//                   flex: 6,
//                   child: Text(
//                     items[i].$2,
//                     textAlign: TextAlign.right,
//                     style: const TextStyle(
//                       fontSize: 13.5,
//                       fontWeight: FontWeight.w600,
//                       color: AdminEmpColors.text,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (i != items.length - 1)
//             const Divider(height: 1, color: Color(0xFFEDEFF3)),
//         ],
//       ],
//     );
//   }
// }


import 'package:flutter/material.dart';

import '../models/admin_employee_model.dart';
import '../models/admin_employee_profile_models.dart';
import 'admin_employee_theme.dart';
import 'admin_profile_metrics_card.dart';
import 'admin_profile_common.dart';

/// "Attendance & Work Hours Metrics" + "Account & Company Info".
class AdminProfileOverviewTab extends StatelessWidget {
  final AdminEmployeeModel employee;
  final AdminAttendanceSummary summary;
  final AdminProfileExtra extra;

  const AdminProfileOverviewTab({
    super.key,
    required this.employee,
    required this.summary,
    required this.extra,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.of(context).size.width < 600;

    return Column(
      children: [
        AdminProfileMetricsCard(summary: summary),
        SizedBox(height: mobile ? 14 : 14),
        _accountInfo(mobile),
      ],
    );
  }

  // ------------------------------------------------------------
  // account & company info
  // ------------------------------------------------------------

  Widget _accountInfo(bool mobile) {
    final e = employee;
    final status = e.status.isEmpty ? '—' : adminProfTitle(e.status);

    final items = [
      ('EMAIL', adminProfOrDash(e.email)),
      ('PHONE', adminProfOrDash(e.phone)),
      ('ACCOUNT STATUS', status),
      ('LAST LOGIN', adminProfDateTime(extra.lastLogin)),
      ('COMPANY', adminProfOrDash(extra.companyName)),
      ('COMPANY TIMEZONE', adminProfOrDash(extra.timezone)),
    ];

    return AdminProfileCard(
      padding: mobile
          ? const EdgeInsets.fromLTRB(16, 16, 16, 6)
          : const EdgeInsets.fromLTRB(22, 16, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminProfileSectionTitle('Account & Company Info'),
          SizedBox(height: mobile ? 12 : 12),
          const Divider(height: 1, color: Color(0xFFEDEFF3)),
          SizedBox(height: mobile ? 2 : 12),
          if (mobile) _mobileRows(items) else AdminInfoGrid(items: items),
        ],
      ),
    );
  }

  /// Phone: label on the left, value on the right.
  Widget _mobileRows(List<(String, String)> items) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    items[i].$1,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AdminEmpColors.muted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Text(
                    items[i].$2,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AdminEmpColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (i != items.length - 1)
            const Divider(height: 1, color: Color(0xFFEDEFF3)),
        ],
      ],
    );
  }
}