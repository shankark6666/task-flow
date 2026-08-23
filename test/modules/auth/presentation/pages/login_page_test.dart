import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/modules/auth/presentation/pages/login_page.dart';

import '../../../../helpers/app_harness.dart';

void main() {
  Future<void> pumpLogin(WidgetTester tester) =>
      pumpPage(tester, const LoginPage());

  testWidgets('shows both fields and the sign-in action', (tester) async {
    await bootTestApp();
    await pumpLogin(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Work email'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('refuses to submit an empty form and says what is missing',
      (tester) async {
    await bootTestApp();
    await pumpLogin(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('rejects a malformed email before any request', (tester) async {
    await bootTestApp();
    await pumpLogin(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Work email'),
      'not-an-email',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      testPassword,
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('surfaces a wrong password as an error, not a crash',
      (tester) async {
    await bootTestApp();
    await pumpLogin(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Work email'),
      adminEmail,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'definitely-wrong',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password'), findsOneWidget);
  });

  testWidgets('shows a spinner while the credentials are being checked',
      (tester) async {
    await bootTestApp();
    // Latency back on for this one test: without a request in flight there is
    // no in-flight state to observe.
    await sl<MockConfigService>().setArtificialLatency(true);
    await pumpLogin(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Work email'),
      adminEmail,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      testPassword,
    );
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.text('Sign in'), findsNothing);

    await tester.pumpAndSettle();
  });

  testWidgets('the password is obscured until the reveal is tapped',
      (tester) async {
    await bootTestApp();
    await pumpLogin(tester);

    final field = find.widgetWithText(TextField, 'Password');
    expect(tester.widget<TextField>(field).obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(field).obscureText, isFalse);
  });
}
