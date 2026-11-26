// lib/features/employee/dashboard/widgets/emp_dash_breakdown_chart.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/emp_dash_attendance_model.dart';

/// "Monthly Performance Breakdown" donut.
///
/// Shows the WHOLE month: the centre number is the number of days of the
/// month (28 / 29 / 30 / 31) and every day is in exactly one segment:
/// Present, Late, Half Day, Absent, Leave, Off / Holiday, or "No record yet"
/// (today and the days still to come).
class EmpDashBreakdownChart extends StatelessWidget {
  /// presentDays = present only (late and half days are NOT inside it),
  /// lateArrivals, halfDays, absences are used for the segments.
  final EmpDashAttendanceSummary summary;

  final int onLeaveDays;

  /// Days of the month (28 / 29 / 30 / 31). null = sum of the segments.
  final int? monthDays;

  /// Weekly offs + holidays.
  final int offDays;

  /// Days with no record yet (today / future).
  final int pendingDays;

  const EmpDashBreakdownChart({
    super.key,
    required this.summary,
    this.onLeaveDays = 0,
    this.monthDays,
    this.offDays = 0,
    this.pendingDays = 0,
  });

  static const Color _textDark = Color(0xFF18212F);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  List<_Seg> get _segments => [
    _Seg('Present', summary.presentDays, const Color(0xFF159957), always: true),
    _Seg('Late', summary.lateArrivals, const Color(0xFFD99000), always: true),
    _Seg('Half Day', summary.halfDays, const Color(0xFF2563EB), always: true),
    _Seg('Absent', summary.absences, const Color(0xFFD64545), always: true),
    _Seg('Leave', onLeaveDays, const Color(0xFF8B5CF6)),
    _Seg('Off / Holiday', offDays, const Color(0xFF9CA3AF)),
    _Seg('No record yet', pendingDays, const Color(0xFFD1D5DB)),
  ];

  @override
  Widget build(BuildContext context) {
    final segs = _segments;
    final sum = segs.fold<int>(0, (a, s) => a + s.value);
    final total = monthDays ?? sum;

    final legendItems = [
      for (final s in segs)
        if (s.always || s.value > 0) _LegendItem(seg: s, total: total),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly Performance Breakdown',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 560;

              final donut = _Donut(segments: segs, total: total);

              final legend = Wrap(
                spacing: 28,
                runSpacing: 16,
                children: legendItems,
              );

              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    donut,
                    const SizedBox(height: 20),
                    Align(alignment: Alignment.centerLeft, child: legend),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  donut,
                  const SizedBox(width: 36),
                  Expanded(child: legend),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Seg {
  final String label;
  final int value;
  final Color color;

  /// Shown in the legend even when the value is 0.
  final bool always;

  const _Seg(this.label, this.value, this.color, {this.always = false});
}

class _LegendItem extends StatelessWidget {
  final _Seg seg;
  final int total;

  const _LegendItem({required this.seg, required this.total});

  @override
  Widget build(BuildContext context) {
    final percent = total <= 0 ? 0 : (seg.value * 100 / total).round();

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: seg.color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${seg.label} (${seg.value})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: EmpDashBreakdownChart._textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$percent% of month',
              style: const TextStyle(
                fontSize: 12,
                color: EmpDashBreakdownChart._muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Donut extends StatelessWidget {
  final List<_Seg> segments;
  final int total;

  const _Donut({required this.segments, required this.total});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 176,
      height: 176,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(176, 176),
                painter: _DonutPainter(
                  segments: segments,
                  total: total,
                  progress: progress,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: EmpDashBreakdownChart._textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'DAYS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                      color: EmpDashBreakdownChart._muted,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<_Seg> segments;
  final int total;
  final double progress;

  const _DonutPainter({
    required this.segments,
    required this.total,
    required this.progress,
  });

  static const double _stroke = 26;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);

    // background ring
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = const Color(0xFFF1F2F4),
    );

    if (total <= 0) return;

    final used = segments.where((s) => s.value > 0).length;
    final gap = used > 1 ? 0.025 : 0.0; // small space between segments

    var start = -math.pi / 2;
    for (final s in segments) {
      if (s.value <= 0) continue;

      final sweep = (s.value / total) * math.pi * 2 * progress;
      final drawSweep = sweep > gap ? sweep - gap : sweep;

      canvas.drawArc(
        rect,
        start + gap / 2,
        drawSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.butt
          ..color = s.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress ||
          old.total != total ||
          old.segments != segments;
}