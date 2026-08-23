import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/presentation/app_status_cubit.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The top-level destinations. Order is the order they appear in the bar.
enum AppDestination {
  dashboard('Home', Icons.dashboard_outlined, Icons.dashboard_rounded),
  projects('Projects', Icons.folder_outlined, Icons.folder_rounded),
  tasks('Tasks', Icons.checklist_outlined, Icons.checklist_rounded),
  inbox('Inbox', Icons.notifications_outlined, Icons.notifications_rounded),
  settings('Settings', Icons.person_outline_rounded, Icons.person_rounded);

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const AppDestination(this.label, this.icon, this.selectedIcon);

  AppLink get link => switch (this) {
        AppDestination.dashboard => AppLink.toDashboard(),
        AppDestination.projects => AppLink.toProjects(),
        AppDestination.tasks => AppLink.toTasks(projectId: ''),
        AppDestination.inbox => AppLink.toNotifications(),
        AppDestination.settings => AppLink.toSettings(),
      };
}

/// The frame every authenticated screen sits in: app bar, ambient status
/// banners, and navigation that adapts to the width — a bottom bar on a phone,
/// a rail on a tablet, from the same destination list.
class AppShell extends StatelessWidget {
  final String title;
  final Widget body;
  final AppDestination? destination;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? appBarBottom;
  final Widget? leading;

  const AppShell({
    super.key,
    required this.title,
    required this.body,
    this.destination,
    this.actions = const [],
    this.floatingActionButton,
    this.appBarBottom,
    this.leading,
  });

  void _goTo(AppDestination target) {
    if (target == destination) return;
    sl<AppState>().goTo(target.link);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = Breakpoints.isTablet(context);
    final index = destination?.index ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: actions,
        bottom: appBarBottom,
        leading: leading,
      ),
      body: BlocBuilder<AppStatusCubit, AppStatus>(
        builder: (context, status) {
          final content = Column(
            children: [
              if (!status.isOnline)
                OfflineBanner(
                  onRetry: () =>
                      context.read<AppStatusCubit>().retryConnection(),
                ),
              if (status.pendingOperations > 0)
                PendingSyncNotice(count: status.pendingOperations),
              Expanded(child: body),
            ],
          );

          if (!isWide || destination == null) return content;

          return Row(
            children: [
              NavigationRail(
                selectedIndex: index,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (i) => _goTo(AppDestination.values[i]),
                destinations: [
                  for (final item in AppDestination.values)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: Text(item.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          );
        },
      ),
      bottomNavigationBar: destination == null || isWide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => _goTo(AppDestination.values[i]),
              destinations: [
                for (final item in AppDestination.values)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
                  ),
              ],
            ),
      floatingActionButton: floatingActionButton,
    );
  }
}

/// Keeps text measures readable on a tablet instead of letting a form stretch
/// to 1200px. Phone layouts are unaffected.
class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ContentWidth({super.key, required this.child, this.maxWidth = 720});

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
