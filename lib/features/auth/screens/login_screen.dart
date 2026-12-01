import '../../../shared/widgets/api_feedback.dart';
import '../../../shared/utils/form_validators.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_submit_button.dart';
import '../../../shared/widgets/app_text_form_field.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_scaffold.dart';

/// Sign in with Laravel Sanctum.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.prefilledEmail});

  /// Filled automatically after a successful registration.
  final String? prefilledEmail;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.prefilledEmail != null) {
      _emailController.text = widget.prefilledEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() => apiAction(context, _submitImpl);

  Future<void> _submitImpl() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(authProvider.notifier)
        .signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    messenger.showSnackBar(
      const SnackBar(content: Text('Welcome back! You are signed in.')),
    );
    // Navigation is handled by the router: it listens to the auth state and
    // redirects away from the auth flow once a user is signed in.
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Sign in to continue managing your day.',
      children: [
        Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.disabled,
          child: Column(
            children: [
              AppTextFormField(
                controller: _emailController,
                label: 'Email',
                hint: 'you@example.com',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: FormValidators.email,
                textInputAction: TextInputAction.next,
              ),
              const FieldGap(),
              AppTextFormField(
                controller: _passwordController,
                label: 'Password',
                hint: 'Password akun',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Masukkan password' : null,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const SizedBox(height: AppSpacing.xl),
        AppSubmitButton(label: 'Sign In', onPressed: _submit),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Gunakan akun Laravel. Sesi berakhir saat halaman dimuat ulang.',
          style: AppTextStyles.caption,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xxl),
        _RegisterLink(),
      ],
    );
  }
}

class _RegisterLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account?",
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        TextButton(
          onPressed: () => context.push(AppRoutes.register),
          child: const Text('Register'),
        ),
      ],
    );
  }
}
