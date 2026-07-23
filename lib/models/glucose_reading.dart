/// A single glucose data point, as returned by the LibreLinkUp
/// `graphData` array (history) or the `glucoseMeasurement` object
/// (latest reading).
class GlucoseReading {
  final DateTime timestamp;
  final double value; // mg/dL
  final int trendArrow; // 1=falling fast .. 3=steady .. 5=rising fast

  const GlucoseReading({
    required this.timestamp,
    required this.value,
    required this.trendArrow,
  });

  factory GlucoseReading.fromJson(Map<String, dynamic> json) {
    return GlucoseReading(
      timestamp: parseLibreTimestamp(json['Timestamp'] as String),
      value: (json['Value'] as num).toDouble(),
      trendArrow: json['TrendArrow'] is int ? json['TrendArrow'] as int : 3,
    );
  }

  /// LibreLinkUp timestamps look like: "6/9/2024 3:45:12 PM"
  static DateTime parseLibreTimestamp(String raw) {
    final match = RegExp(
      r'^(\d{1,2})/(\d{1,2})/(\d{4}) (\d{1,2}):(\d{2}):(\d{2}) ?(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(raw.trim());

    if (match == null) {
      // Fall back to ISO parsing just in case Abbott changes the format.
      return DateTime.tryParse(raw) ?? DateTime.now();
    }

    final month = int.parse(match.group(1)!);
    final day = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    var hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    final meridiem = match.group(7)!.toUpperCase();

    if (meridiem == 'PM' && hour != 12) hour += 12;
    if (meridiem == 'AM' && hour == 12) hour = 0;

    return DateTime(year, month, day, hour, minute, second);
  }

  /// Simple text arrow for the trend code, mirrors the LLU app.
  String get arrowGlyph {
    switch (trendArrow) {
      case 1:
        return '↓';
      case 2:
        return '↘';
      case 3:
        return '→';
      case 4:
        return '↗';
      case 5:
        return '↑';
      default:
        return '→';
    }
  }
}

/// A connected patient/sensor, from `llu/connections`.
class LibrePatient {
  final String patientId;
  final String firstName;
  final String lastName;
  final int targetLow;
  final int targetHigh;
  final GlucoseReading? latest;
  final DateTime? sensorActivatedAt;

  const LibrePatient({
    required this.patientId,
    required this.firstName,
    required this.lastName,
    required this.targetLow,
    required this.targetHigh,
    this.latest,
    this.sensorActivatedAt,
  });

  String get displayName => firstName.isNotEmpty ? firstName : lastName;

  /// Days the current sensor has been worn, or null if unknown.
  int? get sensorAgeDays {
    if (sensorActivatedAt == null) return null;
    return DateTime.now().difference(sensorActivatedAt!).inDays;
  }

  factory LibrePatient.fromJson(Map<String, dynamic> json) {
    final alarmRules = json['alarmRules'] as Map<String, dynamic>?;
    final low = alarmRules?['low'] as int? ?? 70;
    final high = alarmRules?['high'] as int? ?? 180;

    final measurement = json['glucoseMeasurement'] as Map<String, dynamic>?;

    // The sensor's activation time comes back as a unix-seconds epoch
    // under `sensor.a`. Not every account/response includes it, so
    // this is treated as optional.
    final sensor = json['sensor'] as Map<String, dynamic>?;
    final activationEpoch = sensor?['a'];
    final activatedAt = activationEpoch is int
        ? DateTime.fromMillisecondsSinceEpoch(activationEpoch * 1000)
        : null;

    return LibrePatient(
      patientId: json['patientId'] as String,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      targetLow: low,
      targetHigh: high,
      latest: measurement != null ? GlucoseReading.fromJson(measurement) : null,
      sensorActivatedAt: activatedAt,
    );
  }
}
