/// Formats a number of seconds as MM:SS, or HH:MM:SS if there's at least
/// one hour on the clock.
String formatSeconds(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final h = clamped ~/ 3600;
  final m = (clamped % 3600) ~/ 60;
  final s = clamped % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) {
    return '${h.toString().padLeft(2, '0')}:$mm:$ss';
  }
  return '$mm:$ss';
}

/// A single interval in a workout: a duration plus stroke/pedal rate and
/// intensity, both stored as free text so they can describe anything -
/// ("20spm", "easy", "Z2", "max effort", etc).
class WorkoutInterval {
  int durationSeconds;
  String spm;
  String intensity;

  WorkoutInterval({
    required this.durationSeconds,
    required this.spm,
    required this.intensity,
  });

  factory WorkoutInterval.fromJson(Map<String, dynamic> json) {
    return WorkoutInterval(
      durationSeconds: json['durationSeconds'] as int,
      spm: json['spm'] as String,
      intensity: json['intensity'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'durationSeconds': durationSeconds,
    'spm': spm,
    'intensity': intensity,
  };

  String get formattedDuration => formatSeconds(durationSeconds);
}