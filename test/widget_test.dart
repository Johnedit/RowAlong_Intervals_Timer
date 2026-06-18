import 'package:flutter_test/flutter_test.dart';

import 'package:rowalong_intervals_timer/main.dart';

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const WorkoutTimerApp());
    await tester.pump();
  });
}
 