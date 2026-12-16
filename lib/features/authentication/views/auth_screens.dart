import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/auth_account.dart';
import '../viewmodels/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.resume});
  final String? resume;
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final operation = ref.watch(authViewModelProvider);
    return _AuthPage(
      title: 'Welcome back',
      subtitle: 'Sign in to your Ceylon Odyssey account.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OperationMessage(operation),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: !_visible,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _visible ? 'Hide password' : 'Show password',
                  onPressed: () => setState(() => _visible = !_visible),
                  icon: Icon(
                    _visible ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Enter your password.' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(
                  '/forgot-password',
                  extra: widget.resume == null
                      ? null
                      : Uri.parse(widget.resume!),
                ),
                child: const Text('Forgot password?'),
              ),
            ),
            FilledButton(
              onPressed: operation.isLoading ? null : _submit,
              child: operation.isLoading
                  ? const _ProgressLabel('Signing in...')
                  : const Text('Login'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: operation.isLoading ? null : _continueAsGuest,
              child: const Text('Continue as guest'),
            ),
            TextButton(
              onPressed: () => context.push(
                '/register',
                extra: widget.resume == null ? null : Uri.parse(widget.resume!),
              ),
              child: const Text('Create account'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final account = await runAuthAction<AuthAccount>(
      ref,
      (repo) => repo.signIn(email: _email.text, password: _password.text),
    );
    if (account != null && mounted) {
      context.go(
        account.emailVerified ? (widget.resume ?? '/') : '/verify-email',
        extra: widget.resume == null ? null : Uri.parse(widget.resume!),
      );
    }
  }

  Future<void> _continueAsGuest() async {
    await runAuthAction<void>(ref, (repo) => repo.signOut());
    if (mounted && ref.read(authViewModelProvider).succeeded) context.go('/');
  }
}

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key, this.resume});
  final String? resume;
  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _visible = false;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final operation = ref.watch(authViewModelProvider);
    return _AuthPage(
      title: 'Create your account',
      subtitle: 'Save your account details for future travel enquiries.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OperationMessage(operation),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Enter your full name.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: !_visible,
              autofillHints: const [AutofillHints.newPassword],
              decoration: _passwordDecoration(
                _visible,
                () => setState(() => _visible = !_visible),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Use at least 6 characters.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmation,
              obscureText: !_visible,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (v) =>
                  v != _password.text ? 'Passwords do not match.' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: operation.isLoading ? null : _submit,
              child: operation.isLoading
                  ? const _ProgressLabel('Creating account...')
                  : const Text('Register'),
            ),
            TextButton(
              onPressed: () => context.push(
                '/login',
                extra: widget.resume == null ? null : Uri.parse(widget.resume!),
              ),
              child: const Text('Already have an account? Login'),
            ),
            TextButton(
              onPressed: operation.isLoading ? null : _continueAsGuest,
              child: const Text('Continue as guest'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final result = await runAuthAction<RegistrationOutcome>(
      ref,
      (repo) => repo.register(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      ),
    );
    if (result != null && mounted) {
      final message = !result.displayNameSaved
          ? 'Your account was created, but your name could not be saved. Update it from Profile after signing in.'
          : result.verificationEmailSent
          ? 'Your account was created. Check your inbox to verify your email.'
          : 'Your account was created, but the verification email could not be sent. You can resend it from this screen.';
      ref.read(authViewModelProvider.notifier).showMessage(message);
      context.go(
        '/verify-email',
        extra: widget.resume == null ? null : Uri.parse(widget.resume!),
      );
    }
  }

  Future<void> _continueAsGuest() async {
    await runAuthAction<void>(ref, (repo) => repo.signOut());
    if (mounted && ref.read(authViewModelProvider).succeeded) context.go('/');
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.resume});
  final String? resume;
  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final operation = ref.watch(authViewModelProvider);
    return _AuthPage(
      title: 'Reset your password',
      subtitle: 'Enter your email and we’ll send reset instructions if an account can receive them.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OperationMessage(operation),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: operation.isLoading ? null : _submit,
              child: operation.isLoading
                  ? const _ProgressLabel('Sending...')
                  : const Text('Send reset instructions'),
            ),
            TextButton(
              onPressed: () => context.go(
                '/login',
                extra: widget.resume == null ? null : Uri.parse(widget.resume!),
              ),
              child: const Text('Back to login'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await runAuthAction<void>(
      ref,
      (repo) => repo.sendPasswordReset(_email.text),
      genericRecoveryMessage: true,
    );
  }
}

class VerifyEmailScreen extends ConsumerWidget {
  const VerifyEmailScreen({super.key, this.resume});
  final String? resume;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final account = session.asData?.value;
    final operation = ref.watch(authViewModelProvider);
    return _AuthPage(
      title: 'Verify your email',
      subtitle: account?.email.isNotEmpty == true
          ? 'A verification link was sent to ${account!.email}.'
          : 'Check your email for a verification link.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OperationMessage(operation),
          const Icon(Icons.mark_email_unread_outlined, size: 54),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: operation.isLoading
                ? null
                : () => _refreshVerification(context, ref),
            child: const Text('I have verified my email'),
          ),
          OutlinedButton(
            onPressed: operation.isLoading
                ? null
                : () async {
                    await runAuthAction<void>(
                      ref,
                      (repo) => repo.resendVerification(),
                      successMessage: 'Verification email sent.',
                    );
                  },
            child: const Text('Resend verification email'),
          ),
          TextButton(
            onPressed: operation.isLoading
                ? null
                : () async {
                    await runAuthAction<void>(ref, (repo) => repo.signOut());
                    if (context.mounted &&
                        ref.read(authViewModelProvider).succeeded) {
                      context.go('/');
                    }
                  },
            child: const Text('Continue as guest'),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshVerification(BuildContext context, WidgetRef ref) async {
    await runAuthAction<void>(ref, (repo) => repo.reloadCurrentUser());
    if (!ref.read(authViewModelProvider).succeeded) return;
    ref.invalidate(authSessionProvider);
    try {
      final refreshedAccount = await ref.read(authSessionProvider.future);
      if (!context.mounted) return;
      if (refreshedAccount?.emailVerified == true) {
        context.go(resume ?? '/');
      } else {
        ref
            .read(authViewModelProvider.notifier)
            .showMessage(
              'Email is still not verified. Open the link in your inbox and try again.',
              isError: true,
            );
      }
    } catch (_) {
      if (context.mounted) {
        ref
            .read(authViewModelProvider.notifier)
            .showMessage(
              'Account status could not be refreshed. Check your connection and try again.',
              isError: true,
            );
      }
    }
  }
}

class _AuthPage extends StatelessWidget {
  const _AuthPage({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ceylon Odyssey')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 24),
              Card(
                child: Padding(padding: const EdgeInsets.all(20), child: child),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _OperationMessage extends StatelessWidget {
  const _OperationMessage(this.state);
  final AuthOperationState state;
  @override
  Widget build(BuildContext context) {
    if (state.message == null) return const SizedBox.shrink();
    final color = state.isError
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        liveRegion: true,
        child: Text(state.message!, style: TextStyle(color: color)),
      ),
    );
  }
}

class _ProgressLabel extends StatelessWidget {
  const _ProgressLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      const SizedBox(width: 10),
      Text(text),
    ],
  );
}

InputDecoration _passwordDecoration(bool visible, VoidCallback toggle) =>
    InputDecoration(
      labelText: 'Password',
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        tooltip: visible ? 'Hide password' : 'Show password',
        onPressed: toggle,
        icon: Icon(visible ? Icons.visibility_off : Icons.visibility),
      ),
    );

String? _validateEmail(String? value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? null
    : 'Enter a valid email address.';
