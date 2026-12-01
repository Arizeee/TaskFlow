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

enum _ForgotView { form, sent }

/// Two-state screen: request a reset link → confirmation view.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  _ForgotView _view = _ForgotView.form;
  String _sentTo = '';

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    final email = _emailController.text.trim();
    await ref.read(authProvider.notifier).requestPasswordReset(email: email);
    messenger.showSnackBar(
      SnackBar(content: Text('Reset link sent to $email (mock).')),
    );
    if (mounted) {
      setState(() {
        _sentTo = email;
        _view = _ForgotView.sent;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_view == _ForgotView.sent) {
      return _SentView(email: _sentTo, onResend: _submit);
    }
    return AuthScaffold(
      title: 'Reset password',
      subtitle: "Enter your account's email and we'll send you a reset link.",
      children: [
        Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.disabled,
          child: AppTextFormField(
            controller: _emailController,
            label: 'Email',
            hint: 'you@example.com',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: FormValidators.email,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppSubmitButton(label: 'Send Reset Link', onPressed: _submit),
      ],
    );
  }
}

class _SentView extends StatelessWidget {
  const _SentView({required this.email, required this.onResend});

  final String email;
  final Future<void> Function() onResend;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Check your email',
      subtitle: 'We sent a password reset link to',
      showBackButton: false,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: AppSpacing.xl),
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mark_email_read_outlined,
                size: 44,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              email,
              style: AppTextStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              'Follow the link in the email to set a new password. If it does not arrive, check your spam folder or resend it.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppSubmitButton(label: 'Resend Email', onPressed: onResend),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.go(AppRoutes.login),
                child: const Text('Back to Sign In'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
