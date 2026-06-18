import 'dart:convert';
import 'package:http/http.dart' as http;

/// Thrown when a request to the web workout API fails.
class WebWorkoutApiException implements Exception {
  final String message;
  WebWorkoutApiException(this.message);

  @override
  String toString() => message;
}

/// Summary info shown in the workout picker list (no CSV body, to keep
/// the list call cheap).
class WebWorkoutSummary {
  final String id;
  final String name;
  final String updatedAt;

  WebWorkoutSummary({
    required this.id,
    required this.name,
    required this.updatedAt,
  });

  factory WebWorkoutSummary.fromJson(Map<String, dynamic> json) {
    return WebWorkoutSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }
}

/// Talks to the RowAlong Timer Workouts PHP backend hosted on
/// rowalong.com. If you ever move the web app to a different path or
/// domain, this is the only place that needs to change.
class WebWorkoutApi {
  static const String baseUrl =
      'https://www.rowalong.com/timerworkouts/api.php';

  static Future<List<WebWorkoutSummary>> list() async {
    final Uri uri = Uri.parse('$baseUrl?action=list');
    final response = await http.get(uri).timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw WebWorkoutApiException(
            'The request timed out. Check your connection and try again.',
          ),
        );

    if (response.statusCode != 200) {
      throw WebWorkoutApiException(
        'Could not load the workout list (HTTP ${response.statusCode}).',
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final items = (body['workouts'] as List<dynamic>? ?? []);
    return items
        .map((e) => WebWorkoutSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<String> fetchCsv(String id) async {
    final Uri uri = Uri.parse(
      '$baseUrl?action=get&id=${Uri.encodeQueryComponent(id)}',
    );
    final response = await http.get(uri).timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw WebWorkoutApiException(
            'The request timed out. Check your connection and try again.',
          ),
        );

    if (response.statusCode != 200) {
      throw WebWorkoutApiException(
        'Could not load that workout (HTTP ${response.statusCode}).',
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['csv'] as String;
  }
}
