import 'dart:async';

import 'package:flutter/material.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/route_action.dart';
import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/modules/auth/domain/repositories/auth_repository.dart';

/// The page stack, and the guard in front of it.
///
/// Navigation is a list of pages this object owns; the delegate just renders
/// it. Every navigation passes through [goTo], which is where the router-level
/// auth check lives: a deep link into an authenticated screen without a valid
/// session lands on Login instead. That is the first of three checks — the use
/// cases enforce roles, and the backend enforces everything again.
class AppState extends ChangeNotifier {
  final AuthRepository _authRepository;
  final AuthEventBus _eventBus;

  late final StreamSubscription<void> _sessionExpiredSubscription;

  List<Page<Object?>> _pages = [];

  AppState(this._authRepository, this._eventBus) {
    _pages = [_buildPage(AppLink.toSplash())];
    _sessionExpiredSubscription = _eventBus.onSessionExpired.listen(
      (_) => goTo(AppLink.toLogin()),
    );
  }

  List<Page<Object?>> get pages => List.unmodifiable(_pages);

  AppLink get currentLink =>
      (_pages.last.arguments as AppLink?) ?? AppLink.toSplash();

  /// [actionOverride] lets a caller push a screen that is normally a top-level
  /// destination — the project-scoped task list, reached from a project, should
  /// keep its back arrow instead of resetting the stack.
  void goTo(AppLink link, {RouteAction? actionOverride}) {
    var target = link;
    if (!_authRepository.hasStoredSession && !target.isAuthRoute) {
      target = AppLink.toLogin();
    }

    final action = actionOverride ?? target.routeAction;
    if (action == RouteAction.replace) {
      _pages = [_buildPage(target)];
    } else {
      _pages = [..._pages, _buildPage(target)];
    }
    notifyListeners();
  }

  void pop() {
    if (_pages.length > 1) {
      _pages = _pages.sublist(0, _pages.length - 1);
      notifyListeners();
    }
  }

  bool canPop() => _pages.length > 1;

  AppLink? routerCurrentConfiguration() =>
      _pages.isNotEmpty ? _pages.last.arguments as AppLink? : null;

  Page<Object?> _buildPage(AppLink link) => MaterialPage<Object?>(
        key: ValueKey('${link.location}${link.options ?? ''}'),
        arguments: link,
        child: AppLink.getScreen(link),
      );

  @override
  void dispose() {
    _sessionExpiredSubscription.cancel();
    super.dispose();
  }
}
