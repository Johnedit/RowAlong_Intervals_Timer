import '../models/workout_interval.dart';

/// Thrown when a CSV file can't be parsed into a workout.
class CsvImportException implements Exception {
  final String message;
  CsvImportException(this.message);

  @override
  String toString() => message;
}

/// Parses a simple CSV file into a list of [WorkoutInterval]s.
///
/// Expected columns: `duration,spm,intensity`
///   - duration: `M:SS` or `H:MM:SS` (e.g. "0:30", "5:00", "1:02:30")
///   - spm: free text, may be left blank
///   - intensity: free text, may be left blank
///
/// A header row starting with "duration" is optional and will be skipped
/// automatically if present.
class CsvImporter {
  static List<WorkoutInterval> parse(String csvContent) {
    final lines = csvContent
        .split(RegExp(r'\r\n|\r|\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      throw CsvImportException('The file is empty.');
    }

    var startIndex = 0;
    if (lines.first.trim().toLowerCase().startsWith('duration')) {
      startIndex = 1;
    }

    final intervals = <WorkoutInterval>[];
    for (var i = startIndex; i < lines.length; i++) {
      final row = _splitCsvLine(lines[i]);
      if (row.isEmpty || row[0].trim().isEmpty) continue;

      final durationText = row[0].trim();
      final spm = row.length > 1 ? row[1].trim() : '';
      final intensity = row.length > 2 ? row[2].trim() : '';

      final seconds = _parseDuration(durationText);
      if (seconds == null) {
        throw CsvImportException(
          'Row ${i + 1}: could not understand duration "$durationText". '
              'Use M:SS or H:MM:SS.',
        );
      }

      intervals.add(WorkoutInterval(
        durationSeconds: seconds,
        spm: spm,
        intensity: intensity,
      ));
    }

    if (intervals.isEmpty) {
      throw CsvImportException('No interval rows were found in the file.');
    }

    return intervals;
  }

  static int? _parseDuration(String text) {
    final parts = text.split(':');
    if (parts.isEmpty || parts.length > 3) return null;
    final nums = <int>[];
    for (final p in parts) {
      final n = int.tryParse(p.trim());
      if (n == null) return null;
      nums.add(n);
    }
    if (nums.length == 3) {
      return nums[0] * 3600 + nums[1] * 60 + nums[2];
    } else if (nums.length == 2) {
      return nums[0] * 60 + nums[1];
    } else {
      return nums[0];
    }
  }

  /// Minimal CSV line splitter that supports quoted fields containing
  /// commas (e.g. "Hard, Then Easy"). No external package required.
  static List<String> _splitCsvLine(String line) {
    final result = <String>[];
    final buffer = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        result.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }
    result.add(buffer.toString());
    return result;
  }
}