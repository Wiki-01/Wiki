import 'package:flutter_test/flutter_test.dart';

import 'package:snake_game/main.dart';

void main() {
  testWidgets('Snake app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const SnakeApp());

    expect(find.text('Snake'), findsOneWidget);
    expect(find.text('Score: 0'), findsOneWidget);
  });
}
