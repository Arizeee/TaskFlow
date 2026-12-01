import '../../../shared/widgets/api_feedback.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/utils/form_validators.dart';
import '../../../shared/widgets/app_submit_button.dart';
import '../../../shared/widgets/app_text_form_field.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_scaffold.dart';

/// Mock registration: validates the form, then returns to Login with the
/// email prefilled.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _agreeTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() => apiAction(context, _submitImpl);

  Future<void> _submitImpl() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_agreeTerms) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please accept the terms to continue.')),
      );
      return;
    }
    final email = _emailController.text.trim();
    await ref
        .read(authProvider.notifier)
        .register(
          name: _nameController.text.trim(),
          email: email,
          password: _passwordController.text,
        );
    messenger.showSnackBar(
      const SnackBar(content: Text('Account created — please sign in.')),
    );
    // Router redirects after the registration token is accepted.
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Create your account',
      subtitle: 'Start organizing tasks, schedules, and habits in one place.',
      children: [
        Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.disabled,
          child: Column(
            children: [
              AppTextFormField(
                controller: _nameController,
                label: 'Full Name',
                hint: 'e.g. Andi Pratama',
                prefixIcon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: FormValidators.name,
              ),
              const FieldGap(),
              AppTextFormField(
                controller: _emailController,
                label: 'Email',
                hint: 'you@example.com',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: FormValidators.email,
              ),
              const FieldGap(),
              AppTextFormField(
                controller: _passwordController,
                label: 'Password',
                hint: 'Minimum 8 characters',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                textInputAction: TextInputAction.next,
                validator: FormValidators.password,
              ),
              const FieldGap(),
              AppTextFormField(
                controller: _confirmController,
                label: 'Confirm Password',
                hint: 'Repeat your password',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: FormValidators.matches(
                  () => _passwordController.text,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        InkWell(
          onTap: () => setState(() => _agreeTerms = !_agreeTerms),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _agreeTerms,
                    onChanged: (v) => setState(() => _agreeTerms = v ?? false),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'I agree to the Terms of Service and Privacy Policy.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppSubmitButton(label: 'Create Account', onPressed: _submit),
        const SizedBox(height: AppSpacing.xxl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Already have an account?',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.login),
              child: const Text('Sign In'),
            ),
          ],
        ),
      ],
    );
  }
}
