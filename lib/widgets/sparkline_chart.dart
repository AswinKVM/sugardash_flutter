import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/glucose_reading.dart';

/// A compact filled line chart, styled like the small glucose history
/// graph shown on Libre display units — dotted trace with the target
/// range's low/high values labeled on the sides, gridlines, and a
/// tap/drag tooltip showing the exact value + time at any point.
class SparklineChart extends StatelessWidget {
  const SparklineChart({
    super.key,
    required this.readings,
    required this.targetLow,
    required this.targetHigh,
    this.lineColor = Colors.white,
    this.dotted = false,
    this.showRangeLabels = false,
  });

  final List<GlucoseReading> readings;
  final int targetLow;
  final int targetHigh;
  final Color lineColor;
  final bool dotted;
  final bool showRangeLabels;

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) {
      return const Center(
        child: Text(
          'No recent data',
          style: TextStyle(color: Colors.white38, fontSize: 11),
        ),
      );
    }

    final spots = <FlSpot>[
      for (var i = 0; i < readings.length; i++) FlSpot(i.toDouble(), readings[i].value),
    ];

    final values = readings.map((r) => r.value);
    final rawMinY = values.reduce((a, b) => a < b ? a : b);
    final rawMaxY = values.reduce((a, b) => a > b ? a : b);
    final minY = (rawMinY - 20).clamp(0, double.infinity);
    final maxY = rawMaxY + 20;
    final yRange = (maxY - minY).clamp(10, double.infinity);
    final yInterval = (yRange / 4).ceilToDouble();

    String bottomTitle(double value) {
      if (readings.isEmpty) return '';
      final index = value.toInt().clamp(0, readings.length - 1);
      if (index == 0 || index == readings.length - 1 || index == readings.length ~/ 2) {
        return DateFormat('h a').format(readings[index].timestamp);
      }
      return '';
    }

    final chart = LineChart(
      LineChartData(
        minY: minY.toDouble(),
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          drawHorizontalLine: true,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (value) => const FlLine(color: Colors.white12, strokeWidth: 0.5),
          getDrawingVerticalLine: (value) => const FlLine(color: Colors.white10, strokeWidth: 0.5),
        ),
        titlesData: FlTitlesData(
          show: true,
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: yInterval,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.round().toString(),
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: readings.length > 1 ? (readings.length - 1) / 2 : 1,
              getTitlesWidget: (value, meta) {
                final label = bottomTitle(value);
                return Text(label, style: const TextStyle(color: Colors.white24, fontSize: 9));
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        // Wider touch-hit area so you don't have to land exactly on a
        // point — drag anywhere across the chart and it snaps to the
        // nearest reading.
        lineTouchData: LineTouchData(
          enabled: true,
          handleBuiltInTouches: true,
          touchSpotThreshold: 40,
          getTouchLineStart: (barData, index) => 0,
          getTouchLineEnd: (barData, index) => double.infinity,
          getTouchedSpotIndicator: (barData, indicators) {
            return indicators.map((index) {
              return TouchedSpotIndicatorData(
                const FlLine(color: Color.fromARGB(60, 255, 0, 0), strokeWidth: 1),
                FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                    radius: 4,
                    color: Colors.white,
                    strokeWidth: 2,
                    strokeColor: lineColor,
                  ),
                ),
              );
            }).toList();
          },
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (touchedSpot) => Colors.black87,
            tooltipRoundedRadius: 8,
            tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((touchedSpot) {
                final index = touchedSpot.x.toInt().clamp(0, readings.length - 1);
                final reading = readings[index];
                return LineTooltipItem(
                  '${reading.value.round()} mg/dL\n${DateFormat('h:mm a').format(reading.timestamp)}',
                  const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                );
              }).toList();
            },
          ),
        ),
        rangeAnnotations: RangeAnnotations(
          horizontalRangeAnnotations: [
            HorizontalRangeAnnotation(
              y1: targetLow.toDouble(),
              y2: targetHigh.toDouble(),
              color: Colors.white.withOpacity(0.06),
            ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.3,
            color: lineColor,
            barWidth: dotted ? 1.8 : 2,
            dashArray: dotted ? [2, 4] : null,
            dotData: const FlDotData(show: false),
            belowBarData: dotted
                ? BarAreaData(show: false)
                : BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        lineColor.withOpacity(0.35),
                        lineColor.withOpacity(0.0),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );

    if (!showRangeLabels) return chart;

    return Row(
      children: [
        Expanded(child: chart),
        const SizedBox(width: 6),
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('$targetHigh', style: const TextStyle(color: Colors.white38, fontSize: 10)),
            Text('$targetLow', style: const TextStyle(color: Colors.white38, fontSize: 10)),
          ],
        ),
      ],
    );
  }
}