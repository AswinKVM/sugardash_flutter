import '../models/glucose_reading.dart';

/// Computed summary stats shown across all dashboard faces/themes.
/// Kept in one place so every face shows identical numbers.
class DashboardStats {
  final String timeInRangeLabel;
  final String percentInRangeValue; // numeric string, e.g. "87", or "--"
  final String sensorUseValue; // numeric string, e.g. "100", or "--"
  final String averageLabel;

  const DashboardStats({
    required this.timeInRangeLabel,
    required this.percentInRangeValue,
    required this.sensorUseValue,
    required this.averageLabel,
  });

  static const empty = DashboardStats(
    timeInRangeLabel: '--',
    percentInRangeValue: '--',
    sensorUseValue: '--',
    averageLabel: '--',
  );

  static DashboardStats compute({
    required List<GlucoseReading> history,
    required int targetLow,
    required int targetHigh,
    required DateTime now,
  }) {
    if (history.isEmpty) return empty;

    final avg = history.map((r) => r.value).reduce((a, b) => a + b) / history.length;

    final inRangeCount =
        history.where((r) => r.value >= targetLow && r.value <= targetHigh).length;
    final percentInRange = (inRangeCount / history.length * 100).round();

    // Sum elapsed time between consecutive readings where the earlier
    // reading was within range — an approximation of "time in range"
    // over the available graph window.
    var inRangeMinutes = 0;
    for (var i = 0; i < history.length - 1; i++) {
      final r = history[i];
      if (r.value >= targetLow && r.value <= targetHigh) {
        inRangeMinutes += history[i + 1].timestamp.difference(r.timestamp).inMinutes;
      }
    }
    final hours = inRangeMinutes ~/ 60;

    // Sensor use — approximated from how much of the requested history
    // window we actually got data for. LibreLinkUp doesn't expose a
    // direct "sensor wear %" field, so this is a best-effort proxy,
    // not the device's real sensor-wear stat.
    const expectedWindowMinutes = 12 * 60;
    final actualWindowMinutes =
        now.difference(history.first.timestamp).inMinutes.clamp(0, expectedWindowMinutes);
    final sensorUse = (actualWindowMinutes / expectedWindowMinutes * 100).round();

    return DashboardStats(
      timeInRangeLabel: hours >= 12 ? '12h+' : '${hours}h',
      percentInRangeValue: '$percentInRange',
      sensorUseValue: '$sensorUse',
      averageLabel: avg.round().toString(),
    );
  }
}
