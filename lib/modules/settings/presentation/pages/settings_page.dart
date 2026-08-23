import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/core/widgets/confirm_dialog.dart';
import 'package:task_flow/core/widgets/status_pill.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/flavors.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// Profile, preferences, and — outside production builds — the controls that
/// make the mock data layer demonstrable: offline mode, artificial latency,
/// forced failures, a data reset and a token expiry trigger.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      SessionScope(builder: (context, session) => _SettingsView(session: session));
}

class _SettingsView extends StatelessWidget {
  final AuthSession session;

  const _SettingsView({required this.session});

  Future<void> _confirmSignOut(BuildContext context) async {
    final sessionBloc = context.read<SessionBloc>();
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Sign out?',
      message:
          'Your saved session will be cleared from this device. Any changes '
          'waiting to sync will be lost.',
      confirmLabel: 'Sign out',
      isDestructive: true,
    );
    if (!confirmed) return;
    sessionBloc.add(const SessionSignOutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppShell(
      title: 'Profile',
      destination: AppDestination.settings,
      body: BlocConsumer<AppSettingsCubit, AppSettingsState>(
        listenWhen: (previous, current) =>
            current.message != null && previous.message != current.message,
        listener: (context, state) => showAppSnackBar(context, state.message!),
        builder: (context, state) {
          final cubit = context.read<AppSettingsCubit>();

          return ContentWidth(
            child: ListView(
              padding: const EdgeInsets.only(bottom: Spacing.xl),
              children: [
                // ── Identity ────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(Spacing.base),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(Spacing.base),
                      child: Row(
                        children: [
                          UserAvatar(user: session.user, size: 52),
                          const SizedBox(width: Spacing.base),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session.user.name,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  session.user.email,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: Spacing.sm),
                                Row(
                                  children: [
                                    StatusPill(
                                      label: session.role.label,
                                      tone: session.isAdmin
                                          ? StatusTone.info
                                          : StatusTone.neutral,
                                      dense: true,
                                    ),
                                    const SizedBox(width: Spacing.sm),
                                    Flexible(
                                      child: Text(
                                        session.organization.name,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Appearance ──────────────────────────────────────────────
                const _SectionHeader('Appearance'),
                RadioGroup<ThemeMode>(
                  groupValue: state.themeMode,
                  onChanged: (mode) {
                    if (mode != null) cubit.setThemeMode(mode);
                  },
                  child: Column(
                    children: [
                      for (final mode in ThemeMode.values)
                        RadioListTile<ThemeMode>(
                          value: mode,
                          title: Text(switch (mode) {
                            ThemeMode.system => 'Match system',
                            ThemeMode.light => 'Light',
                            ThemeMode.dark => 'Dark',
                          }),
                        ),
                    ],
                  ),
                ),

                // ── Debug tools ─────────────────────────────────────────────
                if (Flavor.current.showDebugTools) ...[
                  const _SectionHeader('Simulation (debug builds only)'),
                  SwitchListTile(
                    value: !state.isOnline,
                    onChanged: (offline) => cubit.setOnline(!offline),
                    secondary: const Icon(Icons.wifi_off_rounded),
                    title: const Text('Offline mode'),
                    subtitle: const Text(
                      'Requests fail; screens fall back to saved data',
                    ),
                  ),
                  SwitchListTile(
                    value: state.artificialLatency,
                    onChanged: cubit.setArtificialLatency,
                    secondary: const Icon(Icons.hourglass_bottom_rounded),
                    title: const Text('Artificial delay'),
                    subtitle: const Text('300–800ms per request'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.report_gmailerrorred_rounded),
                    title: const Text('Force a failure'),
                    subtitle: Text(state.forcedFailure.label),
                    trailing: DropdownButton<SimulatedFailure>(
                      value: state.forcedFailure,
                      underline: const SizedBox.shrink(),
                      onChanged: (failure) {
                        if (failure != null) cubit.setForcedFailure(failure);
                      },
                      items: [
                        for (final failure in SimulatedFailure.values)
                          DropdownMenuItem(
                            value: failure,
                            child: Text(failure.label),
                          ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock_clock_rounded),
                    title: const Text('Expire access token'),
                    subtitle: const Text(
                      'The next request 401s and is retried after a refresh',
                    ),
                    trailing: state.isBusy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: state.isBusy ? null : cubit.expireAccessToken,
                  ),
                  ListTile(
                    leading: const Icon(Icons.restart_alt_rounded),
                    title: const Text('Reset mock data'),
                    subtitle: const Text(
                      'Discards local changes and reloads the bundled fixture',
                    ),
                    onTap: state.isBusy
                        ? null
                        : () async {
                            final confirmed = await ConfirmDialog.show(
                              context,
                              title: 'Reset mock data?',
                              message:
                                  'Every project and task you created or edited '
                                  'on this device will be discarded.',
                              confirmLabel: 'Reset',
                              isDestructive: true,
                            );
                            if (confirmed) await cubit.resetMockData();
                          },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.base,
                      vertical: Spacing.sm,
                    ),
                    child: Text(
                      'Tip: a project name or task title starting with '
                      '"${MockBackend.validationTrigger}" is rejected by '
                      'server-side validation, and any id containing '
                      '"${MockBackend.notFoundTrigger}" returns a 404.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],

                // ── Session ─────────────────────────────────────────────────
                const _SectionHeader('Session'),
                ListTile(
                  leading: Icon(
                    Icons.logout_rounded,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Sign out',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: () => _confirmSignOut(context),
                ),
                Padding(
                  padding: const EdgeInsets.all(Spacing.base),
                  child: Text(
                    'TaskFlow • ${Flavor.current.name} build',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.base,
          Spacing.lg,
          Spacing.base,
          Spacing.sm,
        ),
        child: Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 0.8,
              ),
        ),
      );
}
