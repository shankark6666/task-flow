import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/config/router/no_animation_transition_delegate.dart';

class AppRouterDelegate extends RouterDelegate<AppLink>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<AppLink> {
  final AppState appState;

  @override
  final GlobalKey<NavigatorState> navigatorKey;

  AppRouterDelegate({required this.appState})
      : navigatorKey = GlobalKey<NavigatorState>() {
    appState.addListener(notifyListeners);
  }

  @override
  void dispose() {
    appState.removeListener(notifyListeners);
    super.dispose();
  }

  @override
  AppLink? get currentConfiguration => appState.routerCurrentConfiguration();

  @override
  Widget build(BuildContext context) => Navigator(
        key: navigatorKey,
        pages: appState.pages.toList(),
        onDidRemovePage: (_) {
          if (appState.canPop()) appState.pop();
        },
        transitionDelegate: NoAnimationTransitionDelegate(),
      );

  @override
  Future<void> setNewRoutePath(AppLink configuration) async {
    appState.goTo(configuration);
    return SynchronousFuture(null);
  }

  @override
  Future<bool> popRoute() {
    if (appState.canPop()) {
      appState.pop();
      return Future.value(true);
    }
    return Future.value(false);
  }
}
