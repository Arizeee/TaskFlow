import 'package:flutter/material.dart';

import '../../core/theme/app_dimens.dart';

/// Primary action button with built-in async loading state.
/// While [onPressed] runs, the label is replaced by a spinner and
/// the button is disabled — used by every submit action in the app.
class AppSubmitButton extends StatefulWidget {
  const AppSubmitButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;

  @override
  State<AppSubmitButton> createState() => _AppSubmitButtonState();
}

class _AppSubmitButtonState extends State<AppSubmitButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed?.call();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = _busy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18),
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(widget.label),
            ],
          );

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: (widget.onPressed == null || _busy) ? null : _run,
        child: child,
      ),
    );
  }
}
