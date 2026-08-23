import 'package:flutter/material.dart';

/// Top-level destinations swap without a transition — a fade or slide between
/// tabs reads as forward navigation, which these are not.
class NoAnimationTransitionDelegate extends TransitionDelegate<void> {
  @override
  Iterable<RouteTransitionRecord> resolve({
    required List<RouteTransitionRecord> newPageRouteHistory,
    required Map<RouteTransitionRecord?, RouteTransitionRecord>
        locationToExitingPageRoute,
    required Map<RouteTransitionRecord?, List<RouteTransitionRecord>>
        pageRouteToPagelessRoutes,
  }) {
    final results = <RouteTransitionRecord>[];

    for (final pageRoute in newPageRouteHistory) {
      if (pageRoute.isWaitingForEnteringDecision) {
        pageRoute.markForAdd();
      }
      results.add(pageRoute);
    }

    for (final exitingPageRoute in locationToExitingPageRoute.values) {
      if (exitingPageRoute.isWaitingForExitingDecision) {
        exitingPageRoute.markForComplete();
        final pagelessRoutes = pageRouteToPagelessRoutes[exitingPageRoute];
        if (pagelessRoutes != null) {
          for (final pagelessRoute in pagelessRoutes) {
            // A dialog on top of the leaving page may already be closing under
            // its own steam — confirming "Sign out" pops the dialog and
            // replaces the stack in the same frame. Deciding twice for it
            // trips an assertion inside Navigator.
            if (pagelessRoute.isWaitingForExitingDecision) {
              pagelessRoute.markForComplete();
            }
          }
        }
      }
      results.add(exitingPageRoute);
    }

    return results;
  }
}
