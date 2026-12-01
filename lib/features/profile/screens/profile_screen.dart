import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_submit_button.dart';
import '../../../shared/widgets/app_text_form_field.dart';
import '../../auth/models/user.dart';
import '../../auth/providers/auth_provider.dart';

final profileProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final id = ref.watch(authProvider.select((user) => user?.id));
  if (id == null) throw const ApiException('Silakan login kembali.');
  return ref.watch(apiClientProvider).object('GET', '/profile');
});

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _busy = false;

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _edit(User user, {bool password = false}) async {
    if (_busy) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProfileFormDialog(user: user, password: password),
    );
    if (!mounted || result == null) return;
    if (password) {
      _message('Password diperbarui. Silakan login kembali.');
      ref.read(authProvider.notifier).clearSession();
    } else {
      ref.read(authProvider.notifier).applyProfile(result);
      ref.invalidate(profileProvider);
      _message('Profil berhasil diperbarui.');
    }
  }

  Future<void> _photo() => _run(() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (photo == null || !mounted) return;
    if (await photo.length() > 2 * 1024 * 1024) {
      throw const ApiException('Ukuran foto maksimal 2 MB.');
    }
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gunakan foto ini?'),
        content: SizedBox(
          width: 220,
          height: 220,
          child: ClipRRect(
            borderRadius: AppRadius.card,
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Center(child: Text('Gambar tidak dapat ditampilkan.')),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan foto'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final profile = await ref
        .read(apiClientProvider)
        .uploadPhoto(bytes, photo.name);
    if (!mounted) return;
    ref.read(authProvider.notifier).applyProfile(profile);
    ref.invalidate(profileProvider);
    _message('Foto profil diperbarui.');
  });

  Future<void> _deletePhoto() async {
    if (!await _confirm(
          'Hapus foto profil?',
          'Foto akan diganti dengan inisial namamu.',
        ) ||
        !mounted) {
      return;
    }
    await _run(() async {
      final profile = await ref
          .read(apiClientProvider)
          .object('DELETE', '/profile/photo');
      if (!mounted) return;
      ref.read(authProvider.notifier).applyProfile(profile);
      ref.invalidate(profileProvider);
      _message('Foto profil dihapus.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authProvider);
    final result = ref.watch(profileProvider);
    ref.listen(profileProvider, (_, next) {
      if (next.isLoading) return;
      final data = next.asData?.value;
      if (data != null) ref.read(authProvider.notifier).applyProfile(data);
    });
    // Upload/edit responses update auth immediately. The previous GET result
    // can remain cached during refresh and must not override that response.
    final user = account;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final enabled = !_busy && result.hasValue && !result.hasError;
    final photoUrl = user.photoUrl == null
        ? null
        : ref.read(apiClientProvider).resolveMediaUrl(user.photoUrl!);
    final initials = user.name.trim().isEmpty
        ? 'T'
        : user.name.trim().characters.first.toUpperCase();
    final fallback = Container(
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppTextStyles.headlineLarge.copyWith(color: AppColors.primary),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: LayoutBuilder(
        builder: (context, constraints) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileProvider);
            await ref.read(profileProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth > 760
                  ? (constraints.maxWidth - 728) / 2
                  : AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            children: [
              Text('Akun kamu', style: AppTextStyles.headlineLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Kelola informasi pribadi dan keamanan akun.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: ClipOval(
                        child: photoUrl == null
                            ? fallback
                            : Image.network(
                                photoUrl,
                                key: ValueKey(photoUrl),
                                fit: BoxFit.cover,
                                // Laravel's public /storage files do not pass
                                // through API CORS middleware. An HTML image
                                // can display them without canvas CORS access.
                                webHtmlElementStrategy:
                                    WebHtmlElementStrategy.prefer,
                                errorBuilder: (_, _, _) => Container(
                                  color: AppColors.primarySoft,
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.all(8),
                                  child: const Text(
                                    'Foto tidak dapat dimuat',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      user.name,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      user.email,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (user.createdAt != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Bergabung ${DateFormat('dd MMM yyyy').format(user.createdAt!.toLocal())}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.sm,
                      children: [
                        TextButton.icon(
                          onPressed: enabled ? _photo : null,
                          icon: const Icon(
                            Icons.add_a_photo_outlined,
                            size: 18,
                          ),
                          label: const Text('Ganti foto'),
                        ),
                        if (user.photoPath != null)
                          TextButton(
                            onPressed: enabled ? _deletePhoto : null,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            child: const Text('Hapus foto'),
                          ),
                      ],
                    ),
                    Text(
                      'JPG, PNG, atau WebP. Maksimal 2 MB.',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              if (_busy || result.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.lg),
                  child: LinearProgressIndicator(),
                ),
              if (result.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profil belum dapat dimuat',
                          style: AppTextStyles.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          result.error.toString(),
                          style: AppTextStyles.bodySmall,
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(profileProvider),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.xxl),
              Text('Informasi & keamanan', style: AppTextStyles.titleLarge),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ProfileOption(
                      icon: Icons.person_outline_rounded,
                      title: 'Edit profil',
                      subtitle: 'Perbarui nama dan alamat email',
                      onTap: enabled ? () => _edit(user) : null,
                    ),
                    const Divider(),
                    _ProfileOption(
                      icon: Icons.lock_outline_rounded,
                      title: 'Ubah password',
                      subtitle: 'Amankan akun dengan password baru',
                      onTap: enabled ? () => _edit(user, password: true) : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Data akun tersimpan di server. Pada versi web, muat ulang halaman mengakhiri sesi login.',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                onPressed: _busy
                    ? null
                    : () async {
                        if (await _confirm(
                              'Keluar dari TaskFlow?',
                              'Kamu dapat masuk kembali menggunakan email dan password.',
                            ) &&
                            mounted) {
                          await _run(
                            () => ref.read(authProvider.notifier).signOut(),
                          );
                        }
                      },
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Keluar dari akun'),
              ),
              const SizedBox(height: AppSpacing.xxxl),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    enabled: onTap != null,
    onTap: onTap,
    leading: Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: AppRadius.input,
      ),
      child: Icon(icon, color: AppColors.primary),
    ),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}

class _ProfileFormDialog extends ConsumerStatefulWidget {
  const _ProfileFormDialog({required this.user, required this.password});
  final User user;
  final bool password;
  @override
  ConsumerState<_ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends ConsumerState<_ProfileFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.user.name,
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.user.email,
  );
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  bool get _emailChanged => _email.text.trim() != widget.user.email;
  @override
  void dispose() {
    for (final c in [_name, _email, _current, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final response = widget.password
          ? await api.request(
              'PUT',
              '/profile/password',
              data: {
                'current_password': _current.text,
                'password': _password.text,
                'password_confirmation': _confirm.text,
              },
            )
          : await api.request(
              'PUT',
              '/profile',
              data: {
                'name': _name.text.trim(),
                'email': _email.text.trim(),
                if (_emailChanged) 'current_password': _current.text,
              },
            );
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.pop(
        context,
        widget.password
            ? <String, dynamic>{'changed': true}
            : Map<String, dynamic>.from(response['data'] as Map),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: Text(widget.password ? 'Ubah password' : 'Edit profil'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: AbsorbPointer(
              absorbing: _busy,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.password) ...[
                    AppTextFormField(
                      label: 'Nama lengkap',
                      controller: _name,
                      prefixIcon: Icons.person_outline,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const FieldGap(),
                    AppTextFormField(
                      label: 'Email',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.mail_outline,
                      onChanged: (_) => setState(() {}),
                      validator: (v) =>
                          v == null ||
                              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v.trim())
                          ? 'Masukkan email yang valid'
                          : null,
                    ),
                    const FieldGap(),
                  ],
                  if (widget.password || _emailChanged) ...[
                    Text(
                      widget.password
                          ? 'Setelah password diubah, semua sesi akan berakhir. Silakan login kembali.'
                          : 'Masukkan password saat ini untuk mengonfirmasi perubahan email.',
                      style: AppTextStyles.caption,
                    ),
                    const FieldGap(),
                    AppTextFormField(
                      label: 'Password saat ini',
                      controller: _current,
                      obscureText: true,
                      validator: (v) => v == null || v.isEmpty
                          ? 'Password saat ini wajib diisi'
                          : null,
                    ),
                    const FieldGap(),
                  ],
                  if (widget.password) ...[
                    AppTextFormField(
                      label: 'Password baru',
                      controller: _password,
                      obscureText: true,
                      validator: (v) => (v?.length ?? 0) < 8
                          ? 'Minimal 8 karakter'
                          : v == _current.text
                          ? 'Gunakan password yang berbeda'
                          : null,
                    ),
                    const FieldGap(),
                    AppTextFormField(
                      label: 'Konfirmasi password baru',
                      controller: _confirm,
                      obscureText: true,
                      validator: (v) => v != _password.text
                          ? 'Konfirmasi password tidak cocok'
                          : null,
                    ),
                    const FieldGap(),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: Text(
                        _error!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  AppSubmitButton(
                    label: 'Simpan perubahan',
                    onPressed: _busy ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
}
