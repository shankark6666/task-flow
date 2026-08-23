import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/utils/validators.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/modules/auth/presentation/bloc/auth_bloc.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/theme/app_theme.dart';

/// Registration is simulated end to end: the mock backend creates the user, adds
/// them to the first organization as a member, and signs them in. The password
/// is validated and discarded — nothing stores it.
class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<AuthBloc>(),
        child: const _RegisterView(),
      );
}

class _RegisterView extends StatefulWidget {
  const _RegisterView();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
          RegisterSubmitted(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => sl<AppState>().pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            switch (state) {
              case AuthSucceeded(:final session):
                context.read<SessionBloc>().add(SessionSignedIn(session));
                sl<AppState>().goTo(AppLink.toDashboard());
                showAppSnackBar(
                  context,
                  'Welcome to ${session.organization.name}',
                );
              case AuthFailed(:final message):
                showAppSnackBar(context, message, isError: true);
              case AuthInitial():
              case AuthInProgress():
                break;
            }
          },
          builder: (context, state) {
            final isBusy = state is AuthInProgress;
            final fieldErrors =
                state is AuthFailed ? state.fieldErrors : const <String, String>{};

            return ContentWidth(
              maxWidth: 460,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Spacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'You will join as a member of the default organization. '
                        'An admin can change your role later.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Spacing.lg),
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        enabled: !isBusy,
                        decoration: InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          errorText: fieldErrors['name'],
                        ),
                        validator: Validators.fullName,
                      ),
                      const SizedBox(height: Spacing.base),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        enabled: !isBusy,
                        decoration: InputDecoration(
                          labelText: 'Work email',
                          prefixIcon: const Icon(Icons.alternate_email_rounded),
                          errorText: fieldErrors['email'],
                        ),
                        validator: Validators.email,
                      ),
                      const SizedBox(height: Spacing.base),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        enabled: !isBusy,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: 'At least 8 characters, with a number',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          errorText: fieldErrors['password'],
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: Validators.newPassword,
                      ),
                      const SizedBox(height: Spacing.base),
                      TextFormField(
                        controller: _confirmController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        enabled: !isBusy,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                        validator: (value) => Validators.confirmPassword(
                          value,
                          _passwordController.text,
                        ),
                      ),
                      const SizedBox(height: Spacing.lg),
                      FilledButton(
                        onPressed: isBusy ? null : _submit,
                        child: isBusy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Create account'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
