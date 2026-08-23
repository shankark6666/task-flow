import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/main_common.dart';
import 'package:task_flow/modules/projects/presentation/widgets/project_card.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_tile.dart';

import '../helpers/app_harness.dart';

/// End-to-end journeys through the real app: the router, the DI graph, the
/// BLoCs, the repositories and the mock backend, driven only through the UI.
///
/// They run under `flutter test` because there is no network to stand up — the
/// data layer is the thing being exercised, and it is entirely local.
void main() {
  /// Boots the container and starts the app, in that order, inside the test's
  /// own async zone.
  Future<void> launch(WidgetTester tester) async {
    await bootTestApp();
    await tester.pumpWidget(const TaskFlowApp());
    // Pump past the splash by hand: its spinner animates forever, so
    // pumpAndSettle would never find a quiet frame to stop on.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> loginAs(WidgetTester tester, String email) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Work email'),
      email,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      testPassword,
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  Future<void> goToDestination(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  group('login', () {
    testWidgets('an unauthenticated launch lands on Login', (tester) async {
      await launch(tester);

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('valid credentials open the dashboard for the right org',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);

      expect(find.text('Hello, Ava'), findsOneWidget);
      expect(find.text('Projects'), findsWidgets);
    });

    testWidgets('a signed-in session is restored on the next launch',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);

      // Rebuild the widget tree from scratch; the container and its stored
      // tokens survive, exactly as they would across an app restart.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const TaskFlowApp());
      await tester.pumpAndSettle();

      expect(find.text('Hello, Ava'), findsOneWidget);
    });
  });

  group('projects', () {
    testWidgets('lists the organization projects and opens one', (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Projects');

      expect(find.text('Website Relaunch'), findsOneWidget);
      expect(find.text('Mobile App v2'), findsOneWidget);
      // Harborlight's project belongs to another organization.
      expect(find.text('Client Onboarding Revamp'), findsNothing);

      await tester.tap(find.widgetWithText(ProjectCard, 'Website Relaunch'));
      await tester.pumpAndSettle();

      expect(find.text('Tasks'), findsWidgets);
      expect(find.text('Build responsive nav component'), findsOneWidget);
    });

    testWidgets('an admin can delete a project, after confirming',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Projects');

      await tester.tap(find.byTooltip('Project actions').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete project'));
      await tester.pumpAndSettle();

      expect(find.textContaining('This cannot be undone'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Project deleted'), findsOneWidget);
      expect(find.text('Website Relaunch'), findsNothing);
    });

    testWidgets('a member is not offered the delete action at all',
        (tester) async {
      await launch(tester);
      await loginAs(tester, memberEmail);
      await goToDestination(tester, 'Projects');

      await tester.tap(find.byTooltip('Project actions').first);
      await tester.pumpAndSettle();

      expect(find.text('Edit project'), findsOneWidget);
      expect(find.text('Delete project'), findsNothing);
    });
  });

  group('tasks', () {
    testWidgets('lists tasks and opens one', (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Tasks');

      expect(find.byType(TaskTile), findsWidgets);

      await tester.tap(find.text('Build responsive nav component'));
      await tester.pumpAndSettle();

      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Assignee'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Comments'), 200);
      expect(find.text('Comments'), findsOneWidget);
    });

    testWidgets('creates a task and shows it in the list', (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Tasks');

      await tester.tap(find.widgetWithText(FloatingActionButton, 'New task'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Write the launch checklist',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Everything that has to be true before we ship',
      );

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Website Relaunch').last);
      await tester.pumpAndSettle();

      // The submit button sits below the fold on a phone-sized surface.
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create task'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Create task'));
      await tester.pumpAndSettle();

      expect(find.text('Task created'), findsOneWidget);

      // The list behind the form refreshed itself on the way back; the new
      // task is at the end, so scroll to it.
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Write the launch checklist'), findsOneWidget);
    });

    testWidgets('updates a task status from its detail screen', (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Tasks');

      await tester.tap(find.text('Fix broken contact form'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'In review'));
      await tester.pumpAndSettle();

      expect(find.text('Moved to In review'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'In review'))
            .selected,
        isTrue,
      );
    });

    testWidgets('assigns a task to a member of the organization',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Tasks');

      // "SEO audit" ships unassigned.
      await tester.tap(find.text('SEO audit'));
      await tester.pumpAndSettle();

      expect(find.text('Unassigned'), findsWidgets);
      await tester.tap(find.widgetWithText(TextButton, 'Assign'));
      await tester.pumpAndSettle();

      expect(find.text('Assign to'), findsOneWidget);
      await tester.tap(find.text('Priya Nair'));
      await tester.pumpAndSettle();

      expect(find.text('Assignment updated'), findsOneWidget);
      expect(find.text('Priya Nair'), findsOneWidget);
    });
  });

  group('offline', () {
    testWidgets('keeps showing saved data and says it is saved data',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await goToDestination(tester, 'Tasks');
      expect(find.byType(TaskTile), findsWidgets);

      await goToDestination(tester, 'Settings');
      await tester.tap(find.widgetWithText(SwitchListTile, 'Offline mode'));
      await tester.pumpAndSettle();

      await goToDestination(tester, 'Tasks');

      expect(find.textContaining("You're offline"), findsWidgets);
      expect(find.textContaining('Showing saved data'), findsOneWidget);
      expect(find.byType(TaskTile), findsWidgets);
    });
  });

  group('simulated failures', () {
    testWidgets('a forced server error is rendered as a retryable error',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);
      await sl<MockConfigService>()
          .setForcedFailure(SimulatedFailure.serverError);

      await goToDestination(tester, 'Projects');

      expect(
        find.textContaining('Something went wrong on our side'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('logout', () {
    testWidgets('clears the session and blocks the authenticated screens',
        (tester) async {
      await launch(tester);
      await loginAs(tester, adminEmail);

      await goToDestination(tester, 'Settings');
      // Sign out lives at the end of a lazy list; scroll it into existence.
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);

      // A deep link into an authenticated screen is refused now.
      sl<AppState>().goTo(AppLink.toProjects());
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}
