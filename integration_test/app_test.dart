import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/mock/mock_data_store.dart';
import 'package:task_flow/main_common.dart';
import 'package:task_flow/modules/auth/domain/repositories/auth_repository.dart';

/// The same journeys as `test/flows/`, run on a real device or emulator with
/// the real asset bundle, real Keychain/Keystore and real SharedPreferences.
///
///     flutter test integration_test/app_test.dart -d <device>
///
/// The headless suite under `test/flows/` covers the same ground for CI; this
/// exists to prove the platform pieces — secure storage and asset loading —
/// work outside a test double.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const adminEmail = 'ava.admin@nimbusdigital.test';
  const password = 'Password123!';

  Future<void> launch(WidgetTester tester) async {
    // Each test builds the container from scratch; on a device the previous
    // test's registrations are still there otherwise.
    await resetServiceLocator();
    await setupServiceLocator();
    // Start every run from the shipped fixture and a signed-out state.
    await sl<MockDataStore>().reseedFromAsset();
    await sl<MockConfigService>().setArtificialLatency(false);
    await sl<AuthRepository>().logout();

    await tester.pumpWidget(const TaskFlowApp());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Work email'),
      adminEmail,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      password,
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('signs in against the mock credentials', (tester) async {
    await launch(tester);
    expect(find.text('Welcome back'), findsOneWidget);

    await signIn(tester);
    expect(find.text('Hello, Ava'), findsOneWidget);
  });

  testWidgets('lists projects and their tasks', (tester) async {
    await launch(tester);
    await signIn(tester);

    await tester.tap(find.text('Projects').last);
    await tester.pumpAndSettle();
    expect(find.text('Website Relaunch'), findsOneWidget);

    await tester.tap(find.text('Website Relaunch'));
    await tester.pumpAndSettle();
    expect(find.text('Build responsive nav component'), findsOneWidget);
  });

  testWidgets('creates a task, then assigns it', (tester) async {
    await launch(tester);
    await signIn(tester);

    await tester.tap(find.text('Tasks').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FloatingActionButton, 'New task'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Prepare the launch checklist',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description'),
      'Everything that has to be true before we ship',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Website Relaunch').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create task'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create task'));
    await tester.pumpAndSettle();

    expect(find.text('Task created'), findsOneWidget);

    await tester.tap(find.text('SEO audit'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Assign'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Priya Nair'));
    await tester.pumpAndSettle();

    expect(find.text('Assignment updated'), findsOneWidget);
  });
}
