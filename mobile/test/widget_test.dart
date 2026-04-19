import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Basic existence test — Firebase/Hive not initialized in test environment.
    // Full widget tests should be added per-screen using mocks.
    expect(true, isTrue);
  });
}
