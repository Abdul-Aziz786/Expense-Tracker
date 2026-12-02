import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Shared visual language for the dashboard and analytics charts.
abstract final class ChartStyles {
  static const palette = <Color>[
    Color(0xFF4F8DFD),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFF14B8A6),
    Color(0xFFEC4899),
    Color(0xFF6366F1),
    Color(0xFF22C55E),
    Color(0xFFEAB308),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
  ];

  static Color color(int index) => palette[index % palette.length];

  static LinearGradient gradient(
    Color color, {
    double startAlpha = 1,
    double endAlpha = 0.65,
  }) => LinearGradient(
    colors: [
      color.withValues(alpha: startAlpha),
      color.withValues(alpha: endAlpha),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BorderRadius get tooltipRadius => BorderRadius.circular(12);

  static const EdgeInsets tooltipPadding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 8,
  );

  /// Returns a rounded 1/2/5×10^n step for roughly [targetLines] grid lines.
  ///
  /// Amounts are stored in cents, so a fixed interval of 1 would make fl_chart
  /// try to draw hundreds of thousands of lines and stall or OOM the app.
  static double gridInterval(double maxValue, {int targetLines = 4}) {
    final raw = maxValue / targetLines;
    if (!raw.isFinite || raw <= 0) return 1;
    final magnitude = math.pow(10, math.log(raw) / math.ln10).floorToDouble();
    final normalized = raw / magnitude;
    final step = switch (normalized) {
      <= 1 => 1.0,
      <= 2 => 2.0,
      <= 5 => 5.0,
      _ => 10.0,
    };
    return step * magnitude;
  }

  static FlGridData grid(Color color, {required double interval}) => FlGridData(
    show: true,
    drawVerticalLine: false,
    horizontalInterval: interval,
    getDrawingHorizontalLine: (_) => FlLine(
      color: color.withValues(alpha: 0.28),
      strokeWidth: 1,
      dashArray: [4, 6],
    ),
  );

  static FlBorderData border(Color color) => FlBorderData(
    show: true,
    border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.35))),
  );

  static TextStyle tooltipText(Color color) =>
      TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700);
}
