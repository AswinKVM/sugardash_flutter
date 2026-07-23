import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/dashboard_stats.dart';
import '../models/glucose_reading.dart';
import 'sparkline_chart.dart';

class FaceData {
  final LibrePatient patient;
  final GlucoseReading? latest;
  final List<GlucoseReading> history;
  final DashboardStats stats;
  final Color statusColor;
  final String deltaText;

  const FaceData({
    required this.patient,
    required this.latest,
    required this.history,
    required this.stats,
    required this.statusColor,
    required this.deltaText,
  });
}

// --------------------------------------------------------------------- 
// Face 1 — Navy Rings (Fixed alignment)
// ---------------------------------------------------------------------
class NavyRingFace extends StatelessWidget {
  const NavyRingFace({super.key, required this.data});

  final FaceData data;

  static const _panel = Color(0xFF1A1433);
  static const _accent = Color(0xFF00F5FF);

  @override
  Widget build(BuildContext context) {
    final patient = data.patient;
    final latest = data.latest;
    final color = data.statusColor;
    final rangeFraction = latest == null
        ? 0.5
        : ((latest.value - patient.targetLow) / (patient.targetHigh - patient.targetLow))
            .clamp(0.05, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1433), Color(0xFF2A1F4A)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _accent.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final maxBar = constraints.maxWidth * 0.7;
                        final barWidth = (maxBar * rangeFraction).clamp(24.0, maxBar).toDouble();
                        return Row(
                          children: [
                            Container(
                              width: barWidth,
                              height: 10,
                              decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(6)),
                            ),
                            if (data.deltaText.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                data.deltaText,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        latest != null ? latest.value.round().toString() : '--',
                        style: TextStyle(
                            color: color, fontSize: 52, fontWeight: FontWeight.w800, height: 1.0, letterSpacing: -1.5),
                      ),
                      const SizedBox(width: 6),
                      Text(latest?.arrowGlyph ?? '',
                          style: TextStyle(color: color, fontSize: 30, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Graph area - now properly expanded and aligned
                Expanded(
                  flex: 5,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Expanded(
                          child: SparklineChart(
                            readings: data.history,
                            targetLow: patient.targetLow,
                            targetHigh: patient.targetHigh,
                            dotted: true,
                            showRangeLabels: true,
                          ),
                        ),
                        if (data.history.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(DateFormat('h a').format(data.history.first.timestamp),
                                  style: const TextStyle(color: Colors.white30, fontSize: 10)),
                              Text(
                                  DateFormat('h a')
                                      .format(data.history[data.history.length ~/ 2].timestamp),
                                  style: const TextStyle(color: Colors.white30, fontSize: 10)),
                              const Text('Now', style: TextStyle(color: Colors.white30, fontSize: 10)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Stat rings
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: _ring('Time in\nrange', data.stats.timeInRangeLabel)),
                            const SizedBox(width: 10),
                            Expanded(child: _ring('% in range', data.stats.percentInRangeValue)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: _ring('Sensor use', data.stats.sensorUseValue)),
                            const SizedBox(width: 10),
                            Expanded(child: _ring('Average\nglucose', data.stats.averageLabel)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: const TextStyle(color: Colors.white60, fontSize: 10.5, fontWeight: FontWeight.w500, height: 1.15),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _accent, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: _accent.withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(6.0),
                    child: Text(value,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// The rest of the faces remain the same (Purple Gauge, Minimal, Big Number)
class PurpleGaugeFace extends StatelessWidget {
  const PurpleGaugeFace({super.key, required this.data});

  final FaceData data;

  static const _top = Color(0xFF9B4FFF);
  static const _bottom = Color(0xFF4B2EFF);

  @override
  Widget build(BuildContext context) {
    final patient = data.patient;
    final latest = data.latest;
    final parsedPercent = double.tryParse(data.stats.percentInRangeValue);
    final fraction = parsedPercent != null ? (parsedPercent / 100).clamp(0.0, 1.0).toDouble() : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_top, _bottom]),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Text(patient.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            parsedPercent != null ? 'In range ${data.stats.percentInRangeValue}% today' : 'Waiting for data…',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: fraction,
                          strokeWidth: 12,
                          backgroundColor: Colors.white.withOpacity(0.15),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF00F5FF)),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              latest != null ? latest.value.round().toString() : '--',
                              style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w800, height: 1.0),
                            ),
                            Text(latest?.arrowGlyph ?? '',
                                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _chip('Low', '${patient.targetLow}'),
              _chip('Avg', data.stats.averageLabel),
              _chip('High', '${patient.targetHigh}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class MinimalWatchFace extends StatelessWidget {
  const MinimalWatchFace({super.key, required this.data});

  final FaceData data;

  @override
  Widget build(BuildContext context) {
    final patient = data.patient;
    final latest = data.latest;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1433), Colors.black],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF00F5FF).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            patient.displayName.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF00F5FF), fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 3),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  latest != null ? latest.value.round().toString() : '--',
                  style: TextStyle(color: data.statusColor, fontSize: 60, fontWeight: FontWeight.w300, letterSpacing: -1),
                ),
                const SizedBox(width: 8),
                Text(latest?.arrowGlyph ?? '', style: TextStyle(color: data.statusColor, fontSize: 28)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.deltaText.isEmpty ? 'steady' : '${data.deltaText} mg/dL',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SparklineChart(
              readings: data.history,
              targetLow: patient.targetLow,
              targetHigh: patient.targetHigh,
              lineColor: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _stat('AVG', data.stats.averageLabel),
              _stat('RANGE', data.stats.percentInRangeValue == '--' ? '--' : '${data.stats.percentInRangeValue}%'),
              _stat('SENSOR', data.stats.sensorUseValue == '--' ? '--' : '${data.stats.sensorUseValue}%'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: Colors.white24, fontSize: 10, letterSpacing: 1.5)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class BigNumberFace extends StatelessWidget {
  const BigNumberFace({super.key, required this.data});

  final FaceData data;

  @override
  Widget build(BuildContext context) {
    final latest = data.latest;
    final color = data.statusColor;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9B4FFF), Color(0xFFFF3366)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B4FFF).withOpacity(0.6),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              latest != null ? latest.value.round().toString() : '--',
              style: TextStyle(
                color: color,
                fontSize: 170,
                fontWeight: FontWeight.w800,
                height: 1.0,
                letterSpacing: -4,
              ),
            ),
            const SizedBox(width: 20),
            Text(
              latest?.arrowGlyph ?? '',
              style: TextStyle(color: color, fontSize: 100, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}