import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resoroute_mobile/features/auth/login_screen.dart';
import 'package:resoroute_mobile/core/services/cache_service.dart';
import 'package:resoroute_mobile/features/auth/forgot_password_screen.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';

class MockCacheService extends Mock implements CacheService {}

void main() {
  late MockCacheService mockCache;

  setUpAll(() {
    dotenv.env.addAll({
      'BACKEND_HTTP_URL': 'http://10.0.2.2:8000',
      'WEB_FRONTEND_URL': 'http://10.0.2.2:3000',
      'BACKEND_WS_URL': 'ws://10.0.2.2:8000',
      'GOOGLE_MAPS_API_KEY': '',
    });
  });

  setUp(() {
    mockCache = MockCacheService();
  });

  testWidgets('LoginScreen shows email and password fields, and Forgot Password button navigates', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LoginScreen(cache: mockCache),
    ));

    // Verify fields exist
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('SIGN IN'), findsOneWidget);
    
    // Find Forgot Password button
    final forgotPasswordBtn = find.text('Forgot Password?');
    expect(forgotPasswordBtn, findsOneWidget);

    // Tap forgot password
    await tester.tap(forgotPasswordBtn);
    await tester.pumpAndSettle();

    // Verify navigation
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
  });
}
