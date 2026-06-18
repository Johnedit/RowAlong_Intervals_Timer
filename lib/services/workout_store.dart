import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/workout_interval.dart';

/// Saves and loads the list of workout intervals to local device storage,
/// so the workout you set up is still there next time you open the app.
class WorkoutStore {
  static const _key = 'workout_intervals_v1';

  static Future<List<WorkoutInterval>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => WorkoutInterval.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> save(List<WorkoutInterval> intervals) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(intervals.map((e) => e.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}