// import 'package:flutter/material.dart';
//
// import '../models/admin_employee_profile_models.dart';
// import 'admin_employee_theme.dart';
// import 'admin_profile_common.dart';
//
// /// "Attendance & Work Hours Metrics": rate bar, hours bar, log breakdown.
// ///
// /// PHONE (below 600 px): smaller padding, thinner bars and the 5 day boxes
// /// are 3 per row and compact. Web / tablet look as before.
// class AdminProfileMetricsCard extends StatelessWidget {
//   final AdminAttendanceSummary summary;
//
//   /// Monthly target used for the work-hours bar (same as the web: 160 hrs).
//   static const double targetHours = 160;
//
//   const AdminProfileMetricsCard({super.key, required this.summary});
//
//   @override
//   Widget build(BuildContext context) {
//     final mobile = MediaQuery.of(context).size.width < 600;
//
//     final rate = summary.attendanceRate;
//     final hoursPct = (summary.totalHours * 100 / targetHours).clamp(0, 100);
//
//     return AdminProfileCard(
//       padding: mobile
//           ? const EdgeInsets.fromLTRB(14, 16, 14, 16)
//           : const EdgeInsets.fromLTRB(32, 28, 32, 32),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const AdminProfileSectionTitle('Attendance & Work Hours Metrics'),
//           SizedBox(height: mobile ? 16 : 32),
//           _bar(
//             mobile: mobile,
//             label: 'Monthly Attendance Rate',
//             valueText: '${rate.round()}%',
//             fraction: rate / 100,
//             fill: const Color(0xFF22C55E),
//           ),
//           SizedBox(height: mobile ? 14 : 26),
//           _bar(
//             mobile: mobile,
//             label: 'Total Work Hours Recorded',
//             valueText:
//             '${adminProfHours(summary.totalHours)} / ${targetHours.round()} hrs (${hoursPct.round()}%)',
//             fraction: hoursPct / 100,
//             fill: AdminEmpColors.primary,
//           ),
//           SizedBox(height: mobile ? 18 : 30),
//           const AdminProfileSmallCaps('MONTHLY LOG BREAKDOWN'),
//           SizedBox(height: mobile ? 10 : 14),
//           _breakdown(mobile),
//         ],
//       ),
//     );
//   }
//
//   Widget _bar({
//     required bool mobile,
//     required String label,
//     required String valueText,
//     required double fraction,
//     required Color fill,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               child: Text(
//                 label,
//                 style: TextStyle(
//                   fontSize: mobile ? 13 : 15,
//                   fontWeight: FontWeight.w700,
//                   color: AdminEmpColors.text,
//                 ),
//               ),
//             ),
//             const SizedBox(width: 8),
//             Text(
//               valueText,
//               style: TextStyle(
//                 fontSize: mobile ? 12.5 : 14.5,
//                 fontWeight: FontWeight.w700,
//                 color: AdminEmpColors.primary,
//               ),
//             ),
//           ],
//         ),
//         SizedBox(height: mobile ? 8 : 10),
//         ClipRRect(
//           borderRadius: BorderRadius.circular(8),
//           child: TweenAnimationBuilder<double>(
//             tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
//             duration: const Duration(milliseconds: 700),
//             curve: Curves.easeOutCubic,
//             builder: (context, v, _) => LinearProgressIndicator(
//               value: v,
//               minHeight: mobile ? 8 : 14,
//               backgroundColor: const Color(0xFFE5E7EB),
//               valueColor: AlwaysStoppedAnimation<Color>(fill),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _breakdown(bool mobile) {
//     final items = <(String, int, Color, Color, Color)>[
//       ('PRESENT', summary.present, const Color(0xFF16A34A), const Color(0xFFF0FDF4), const Color(0xFFBBF7D0)),
//       ('LATE ARRIVAL', summary.late, const Color(0xFFD97706), const Color(0xFFFFFBEB), const Color(0xFFFDE68A)),
//       ('HALF DAY', summary.halfDay, const Color(0xFF2563EB), const Color(0xFFEFF6FF), const Color(0xFFBFDBFE)),
//       ('ABSENT', summary.absent, const Color(0xFFDC2626), const Color(0xFFFEF2F2), const Color(0xFFFECACA)),
//       ('ON LEAVE', summary.onLeave, const Color(0xFF7C3AED), const Color(0xFFF5F3FF), const Color(0xFFDDD6FE)),
//     ];
//
//     return LayoutBuilder(
//       builder: (context, c) {
//         final cols = c.maxWidth >= 900 ? 5 : (mobile ? 3 : (c.maxWidth >= 560 ? 3 : 2));
//         final gap = mobile ? 8.0 : 16.0;
//         final w = (c.maxWidth - gap * (cols - 1)) / cols;
//
//         return Wrap(
//           spacing: gap,
//           runSpacing: gap,
//           children: [
//             for (final it in items)
//               Container(
//                 width: w,
//                 padding: mobile
//                     ? const EdgeInsets.fromLTRB(10, 9, 10, 10)
//                     : const EdgeInsets.fromLTRB(20, 16, 20, 18),
//                 decoration: BoxDecoration(
//                   color: it.$4,
//                   borderRadius: BorderRadius.circular(mobile ? 10 : 10),
//                   border: Border.all(color: it.$5),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // label never wraps or overflows: it shrinks to fit
//                     FittedBox(
//                       fit: BoxFit.scaleDown,
//                       alignment: Alignment.centerLeft,
//                       child: Text(
//                         it.$1,
//                         maxLines: 1,
//                         style: TextStyle(
//                           fontSize: mobile ? 10.5 : 12,
//                           fontWeight: FontWeight.w700,
//                           letterSpacing: 0.4,
//                           color: it.$3,
//                         ),
//                       ),
//                     ),
//                     SizedBox(height: mobile ? 4 : 8),
//                     if (mobile)
//                       Text.rich(
//                         TextSpan(
//                           children: [
//                             TextSpan(
//                               text: '${it.$2}',
//                               style: const TextStyle(
//                                 fontSize: 20,
//                                 fontWeight: FontWeight.w800,
//                                 color: AdminEmpColors.text,
//                               ),
//                             ),
//                             const TextSpan(
//                               text: ' days',
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 fontWeight: FontWeight.w600,
//                                 color: AdminEmpColors.muted,
//                               ),
//                             ),
//                           ],
//                         ),
//                       )
//                     else
//                       Text(
//                         '${it.$2} days',
//                         style: const TextStyle(
//                           fontSize: 24,
//                           fontWeight: FontWeight.w800,
//                           color: AdminEmpColors.text,
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//           ],
//         );
//       },
//     );
//   }
// }




import 'package:flutter/material.dart';

import '../models/admin_employee_profile_models.dart';
import 'admin_employee_theme.dart';
import 'admin_profile_common.dart';

/// "Attendance & Work Hours Metrics": rate bar, hours bar, log breakdown.
///
/// PHONE (below 600 px): smaller padding, thinner bars and the 5 day boxes
/// are 3 per row and compact. Web / tablet look as before.
class AdminProfileMetricsCard extends StatelessWidget {
  final AdminAttendanceSummary summary;

  /// Monthly target used for the work-hours bar (same as the web: 160 hrs).
  static const double targetHours = 160;

  const AdminProfileMetricsCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.of(context).size.width < 600;

    final rate = summary.attendanceRate;
    final hoursPct = (summary.totalHours * 100 / targetHours).clamp(0, 100);

    return AdminProfileCard(
      padding: mobile
          ? const EdgeInsets.fromLTRB(14, 16, 14, 16)
          : const EdgeInsets.fromLTRB(22, 18, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminProfileSectionTitle('Attendance & Work Hours Metrics'),
          SizedBox(height: mobile ? 16 : 16),
          _bar(
            mobile: mobile,
            label: 'Monthly Attendance Rate',
            valueText: '${rate.round()}%',
            fraction: rate / 100,
            fill: const Color(0xFF22C55E),
          ),
          SizedBox(height: mobile ? 14 : 14),
          _bar(
            mobile: mobile,
            label: 'Total Work Hours Recorded',
            valueText:
            '${adminProfHours(summary.totalHours)} / ${targetHours.round()} hrs (${hoursPct.round()}%)',
            fraction: hoursPct / 100,
            fill: AdminEmpColors.primary,
          ),
          SizedBox(height: mobile ? 18 : 18),
          const AdminProfileSmallCaps('MONTHLY LOG BREAKDOWN'),
          SizedBox(height: mobile ? 10 : 10),
          _breakdown(mobile),
        ],
      ),
    );
  }

  Widget _bar({
    required bool mobile,
    required String label,
    required String valueText,
    required double fraction,
    required Color fill,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: mobile ? 13 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: AdminEmpColors.text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              valueText,
              style: TextStyle(
                fontSize: mobile ? 12.5 : 13,
                fontWeight: FontWeight.w700,
                color: AdminEmpColors.primary,
              ),
            ),
          ],
        ),
        SizedBox(height: mobile ? 8 : 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: mobile ? 8 : 9,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(fill),
            ),
          ),
        ),
      ],
    );
  }

  Widget _breakdown(bool mobile) {
    final items = <(String, int, Color, Color, Color)>[
      ('PRESENT', summary.present, const Color(0xFF16A34A), const Color(0xFFF0FDF4), const Color(0xFFBBF7D0)),
      ('LATE ARRIVAL', summary.late, const Color(0xFFD97706), const Color(0xFFFFFBEB), const Color(0xFFFDE68A)),
      ('HALF DAY', summary.halfDay, const Color(0xFF2563EB), const Color(0xFFEFF6FF), const Color(0xFFBFDBFE)),
      ('ABSENT', summary.absent, const Color(0xFFDC2626), const Color(0xFFFEF2F2), const Color(0xFFFECACA)),
      ('ON LEAVE', summary.onLeave, const Color(0xFF7C3AED), const Color(0xFFF5F3FF), const Color(0xFFDDD6FE)),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 900 ? 5 : (mobile ? 3 : (c.maxWidth >= 560 ? 3 : 2));
        final gap = mobile ? 8.0 : 12.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final it in items)
              Container(
                width: w,
                padding: mobile
                    ? const EdgeInsets.fromLTRB(10, 9, 10, 10)
                    : const EdgeInsets.fromLTRB(14, 10, 14, 11),
                decoration: BoxDecoration(
                  color: it.$4,
                  borderRadius: BorderRadius.circular(mobile ? 10 : 10),
                  border: Border.all(color: it.$5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // label never wraps or overflows: it shrinks to fit
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        it.$1,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: mobile ? 10.5 : 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: it.$3,
                        ),
                      ),
                    ),
                    SizedBox(height: mobile ? 4 : 3),
                    if (mobile)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${it.$2}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AdminEmpColors.text,
                              ),
                            ),
                            const TextSpan(
                              text: ' days',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AdminEmpColors.muted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        '${it.$2} days',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AdminEmpColors.text,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}