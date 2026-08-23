import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/tasks/presentation/pages/tasks_page.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_tile.dart';

import '../../../../helpers/app_harness.dart';

/// The task list through all four of its data states, plus the one-tap status
/// change that the list exists to make cheap.
void main() {
  Future<void> pumpTasks(WidgetTester tester) =>
      pumpPage(tester, const TasksPage(projectId: ''));

  testWidgets('shows skeletons while the first load is in flight',
      (tester) async {
    await bootTestApp(signedInAs: adminEmail);
    await sl<MockConfigService>().setArtificialLatency(true);

    await tester.pumpWidget(wrapPage(const TasksPage(projectId: '')));
    await tester.pump();

    expect(find.byType(ListLoadingView), findsOneWidget);
    expect(find.byType(TaskTile), findsNothing);

    // Bounded pumps, not pumpAndSettle: the skeleton shimmer repeats forever by
    // design, so "settled" is a state this screen never reaches on its own.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TaskTile), findsWidgets);
  });

  testWidgets('renders the organization tasks once loaded', (tester) async {
    await bootTestApp(signedInAs: adminEmail);
    await pumpTasks(tester);

    expect(find.byType(TaskTile), findsWidgets);
    expect(find.text('Build responsive nav component'), findsOneWidget);
    expect(find.text('Fix broken contact form'), findsOneWidget);
    // Harborlight's work belongs to another org and must not appear.
    expect(find.text('Draft onboarding checklist'), findsNothing);
  });

  testWidgets('a search that matches nothing offers a way back out',
      (tester) async {
    await bootTestApp(signedInAs: adminEmail);
    await pumpTasks(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search tasks'),
      'zzzz-no-such-task',
    );
    await tester.pumpAndSettle();

    expect(find.text('No tasks match these filters'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskTile), findsWidgets);
  });

  testWidgets('a failed load shows the error state with a retry',
      (tester) async {
    await bootTestApp(signedInAs: adminEmail);
    await sl<MockConfigService>().setForcedFailure(SimulatedFailure.serverError);

    await pumpTasks(tester);

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    // Recovering is a tap away once the cause is gone.
    await sl<MockConfigService>().setForcedFailure(SimulatedFailure.none);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskTile), findsWidgets);
  });

  testWidgets('going offline with no cache shows the offline error',
      (tester) async {
    await bootTestApp(signedInAs: adminEmail);
    await sl<MockConfigService>().setForcedFailure(SimulatedFailure.timeout);
    await pumpTasks(tester);

    expect(find.byType(ErrorView), findsOneWidget);
    expect(
      find.textContaining('The request took too long'),
      findsOneWidget,
    );
  });

  testWidgets('tapping the status icon advances the task and confirms it',
      (tester) async {
    await bootTestApp(signedInAs: adminEmail);
    await pumpTasks(tester);

    // "Fix broken contact form" starts in To do.
    final tile = find.ancestor(
      of: find.text('Fix broken contact form'),
      matching: find.byType(TaskTile),
    );
    expect(
      find.descendant(of: tile, matching: find.text('To do')),
      findsOneWidget,
    );

    await tester.tap(find.descendant(
      of: tile,
      matching: find.byTooltip('Move to In progress'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Moved to In progress'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Fix broken contact form'),
          matching: find.byType(TaskTile),
        ),
        matching: find.text('In progress'),
      ),
      findsOneWidget,
    );
  });
}
