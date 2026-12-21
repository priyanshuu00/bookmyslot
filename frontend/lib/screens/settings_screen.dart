import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';

const String bookMySlotVersion = 'BookMySlot v3.0';
const String _supportEmail = 'support@bookmyslot.app';

/// Customer account, preferences, notifications, and support hub.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final theme = context.watch<ThemeProvider>();
    final scheme = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AccountCard(
                    user: user,
                    status: status,
                    onTap: () => _openPersonalInfo(context),
                  ),
                  const _SectionHeader('ACCOUNT PREFERENCES'),
                  _SettingsGroup(
                    children: [
                      _SettingsTile(
                        key: const ValueKey('settings-personal-info'),
                        icon: Icons.person_outline,
                        title: 'Personal Information',
                        subtitle: 'Name and email',
                        onTap: () => _openPersonalInfo(context),
                      ),
                      _SettingsTile(
                        key: const ValueKey('settings-change-password'),
                        icon: Icons.lock_outline,
                        title: 'Change Password',
                        subtitle: 'Update your sign-in password',
                        onTap: () => _openChangePassword(context),
                      ),
                    ],
                  ),
                  const _SectionHeader('APP PREFERENCES'),
                  _SettingsGroup(
                    children: [
                      _SettingsTile(
                        key: const ValueKey('settings-appearance'),
                        icon: Icons.palette_outlined,
                        title: 'Appearance',
                        subtitle: _themeModeLabel(theme.mode),
                        onTap: () => _openAppearance(context),
                      ),
                      SwitchListTile(
                        key: const ValueKey('settings-time-format'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        secondary: const _LeadingIcon(
                          icon: Icons.schedule_outlined,
                        ),
                        title: const Text('Time Format'),
                        subtitle: Text(
                          theme.use24HourFormat
                              ? '24-hour (14:30)'
                              : '12-hour (2:30 PM)',
                        ),
                        value: theme.use24HourFormat,
                        onChanged: theme.setUse24HourFormat,
                      ),
                    ],
                  ),
                  const _SectionHeader('NOTIFICATIONS'),
                  _SettingsGroup(
                    children: [
                      _SettingsTile(
                        key: const ValueKey('settings-notifications'),
                        icon: Icons.notifications_outlined,
                        title: 'Notification Settings',
                        subtitle: 'Reminders, timing, and email updates',
                        onTap: () => _openNotifications(context),
                      ),
                    ],
                  ),
                  const _SectionHeader('LEGAL & SUPPORT'),
                  _SettingsGroup(
                    children: [
                      _SettingsTile(
                        key: const ValueKey('settings-help'),
                        icon: Icons.help_outline,
                        title: 'Help Centre (FAQ)',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const _HelpCentrePage(),
                          ),
                        ),
                      ),
                      _SettingsTile(
                        key: const ValueKey('settings-contact'),
                        icon: Icons.mail_outline,
                        title: 'Contact Support',
                        onTap: () => _contactSupport(context),
                      ),
                      _SettingsTile(
                        key: const ValueKey('settings-privacy'),
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Policy',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const _PrivacyPolicyPage(),
                          ),
                        ),
                      ),
                      _SettingsTile(
                        key: const ValueKey('settings-terms'),
                        icon: Icons.description_outlined,
                        title: 'Terms & Conditions',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const _TermsPage(),
                          ),
                        ),
                      ),
                      _SettingsTile(
                        key: const ValueKey('settings-about'),
                        icon: Icons.info_outline,
                        title: 'About BookMySlot',
                        onTap: () => _showAbout(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    key: const ValueKey('settings-sign-out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error, width: 1.5),
                    ),
                    onPressed: () => _confirmSignOut(context),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign Out'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    bookMySlotVersion,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'System',
  ThemeMode.light => 'Light',
  ThemeMode.dark => 'Dark',
};

Future<void> _openPersonalInfo(BuildContext context) async {
  final updated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _PersonalInfoSheet(),
  );
  if (updated == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Profile updated.')));
  }
}

Future<void> _openChangePassword(BuildContext context) async {
  final updated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ChangePasswordSheet(),
  );
  if (updated == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Password updated.')));
  }
}

Future<void> _openAppearance(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final theme = sheetContext.watch<ThemeProvider>();
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SheetTitle(),
              for (final mode in const [
                ThemeMode.system,
                ThemeMode.light,
                ThemeMode.dark,
              ])
                ListTile(
                  title: Text(_themeModeLabel(mode)),
                  trailing: theme.mode == mode
                      ? Icon(
                          Icons.check_circle,
                          color: Theme.of(sheetContext).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    theme.setMode(mode);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _openNotifications(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _NotificationSettingsSheet(),
  );
}

Future<void> _contactSupport(BuildContext context) async {
  final uri = Uri.parse('mailto:$_supportEmail?subject=BookMySlot%20Support');
  var launched = false;
  try {
    launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    launched = false;
  }
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Email us at $_supportEmail')),
      );
  }
}

Future<void> _showAbout(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final textTheme = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: const Text('About BookMySlot'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(bookMySlotVersion, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'BookMySlot helps customers discover local and online '
              'businesses, book appointment slots, and manage bookings with '
              'QR check-in and secure video sessions.',
              style: textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

Future<void> _confirmSignOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Sign out of BookMySlot?'),
      content: const Text(
        'You will need to sign in again to access your bookings.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final auth = context.read<AuthProvider>();
  Navigator.of(context).popUntil((route) => route.isFirst);
  await auth.logout();
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'U';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.user,
    required this.status,
    required this.onTap,
  });

  final User user;
  final AppStatusColors status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const ValueKey('settings-account-card'),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  _initials(user.name),
                  style: textTheme.titleMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: status.available.background,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 14,
                      color: status.available.foreground,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: textTheme.labelSmall?.copyWith(
                        color: status.available.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: scheme.onSurfaceVariant, letterSpacing: 0.8),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final dividerColor = Theme.of(context).dividerTheme.color;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: AppSpacing.md,
            endIndent: AppSpacing.md,
            color: dividerColor,
          ),
        );
      }
      items.add(children[i]);
    }
    return Card(child: Column(children: items));
  }
}

class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, size: 20, color: scheme.primary),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: _LeadingIcon(icon: icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
    );
  }
}

class _PersonalInfoSheet extends StatefulWidget {
  const _PersonalInfoSheet();

  @override
  State<_PersonalInfoSheet> createState() => _PersonalInfoSheetState();
}

class _PersonalInfoSheetState extends State<_PersonalInfoSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: context.read<AuthProvider>().user?.name ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().updateProfile(
        name: _nameController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          bottomInset + AppSpacing.md,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SheetTitle(),
                Text('Personal Information', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  'Email',
                  style: textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  key: const ValueKey('personal-info-email'),
                  initialValue: user?.email ?? '',
                  enabled: false,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Name',
                  style: textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  key: const ValueKey('personal-info-name'),
                  controller: _nameController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    hintText: 'Your full name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 2) {
                      return 'Name must be at least 2 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          bottomInset + AppSpacing.md,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SheetTitle(),
                Text('Change Password', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: AppSpacing.md),
                ],
                TextFormField(
                  key: const ValueKey('password-current'),
                  controller: _currentController,
                  enabled: !_saving,
                  obscureText: _obscureCurrent,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscureCurrent
                          ? 'Show current password'
                          : 'Hide current password',
                      onPressed: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                      icon: Icon(
                        _obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Current password is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const ValueKey('password-new'),
                  controller: _newController,
                  enabled: !_saving,
                  obscureText: _obscureNew,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
                    suffixIcon: IconButton(
                      tooltip: _obscureNew
                          ? 'Show new password'
                          : 'Hide new password',
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').length < 6) {
                      return 'New password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const ValueKey('password-confirm'),
                  controller: _confirmController,
                  enabled: !_saving,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
                    suffixIcon: IconButton(
                      tooltip: _obscureConfirm
                          ? 'Show confirm password'
                          : 'Hide confirm password',
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your new password';
                    }
                    if (value != _newController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Update password'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationSettingsSheet extends StatefulWidget {
  const _NotificationSettingsSheet();

  @override
  State<_NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState
    extends State<_NotificationSettingsSheet> {
  static const Map<int, String> _reminderOptions = {
    5: '5 min',
    15: '15 min',
    30: '30 min',
    60: '1 hour',
  };

  bool _emailBusy = false;
  String? _emailError;

  Future<void> _toggleEmail(bool value) async {
    if (_emailBusy) return;
    final notifications = context.read<NotificationProvider>();
    setState(() {
      _emailBusy = true;
      _emailError = null;
    });
    try {
      await notifications.updateEmailNotifications(value);
    } catch (error) {
      if (mounted) {
        setState(() {
          _emailError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _emailBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = context.watch<NotificationProvider>();
    final emailNotifications =
        context.watch<AuthProvider>().user?.emailNotifications ?? true;
    final phoneEnabled = notifications.localRemindersEnabled;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SheetTitle(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  'Notification Settings',
                  style: textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                key: const ValueKey('notification-phone-reminders'),
                title: const Text('Appointment Reminders & Alerts (Phone)'),
                subtitle: const Text(
                  'Local reminders on this device for bookings',
                ),
                value: phoneEnabled,
                onChanged: notifications.setLocalRemindersEnabled,
              ),
              const Divider(height: 1),
              Opacity(
                opacity: phoneEnabled ? 1 : 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Remind Me Before', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final entry in _reminderOptions.entries)
                            ChoiceChip(
                              label: Text(entry.value),
                              selected:
                                  notifications.reminderMinutesBefore ==
                                  entry.key,
                              onSelected: phoneEnabled
                                  ? (_) => notifications
                                        .setReminderMinutesBefore(entry.key)
                                  : null,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              if (_emailError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    0,
                  ),
                  child: ErrorBanner(message: _emailError!),
                ),
              SwitchListTile(
                key: const ValueKey('notification-email'),
                title: const Text('Email Confirmations & Cancellations'),
                subtitle: Text(
                  _emailBusy
                      ? 'Updating…'
                      : 'Receive booking updates at your email',
                ),
                value: emailNotifications,
                onChanged: _emailBusy ? null : _toggleEmail,
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  'Phone reminders stay on this device. Email updates are '
                  'sent to ${context.watch<AuthProvider>().user?.email ?? 'your email'}.',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpCentrePage extends StatelessWidget {
  const _HelpCentrePage();

  static const List<({String question, String answer})> _faqs = [
    (
      question: 'How do I book a slot?',
      answer:
          'Open Home, search or browse for a business, choose an available '
          'slot, and confirm. Slots are first-come, first-served.',
    ),
    (
      question: 'How does QR check-in work?',
      answer:
          'Open My Bookings or your upcoming appointment and show the QR '
          'ticket. The business scans it at the front desk to check you in.',
    ),
    (
      question: 'How do online Jitsi video sessions work?',
      answer:
          'For online bookings, the video room link unlocks 5 minutes before '
          'the session start time and opens a private Jitsi room.',
    ),
    (
      question: 'Can I cancel a booking?',
      answer:
          'Yes. Open My Bookings, choose Cancel booking, and confirm. The '
          'slot is released for others and the appointment moves to History.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Help Centre (FAQ)')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Card(
                child: Column(
                  children: [
                    for (final faq in _faqs)
                      ExpansionTile(
                        title: Text(faq.question),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            faq.answer,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PolicyPage extends StatelessWidget {
  const _PolicyPage({required this.title, required this.sections});

  final String title;
  final List<({String heading, String body})> sections;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final section in sections) ...[
                    Text(section.heading, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      section.body,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrivacyPolicyPage extends StatelessWidget {
  const _PrivacyPolicyPage();

  @override
  Widget build(BuildContext context) {
    return const _PolicyPage(
      title: 'Privacy Policy',
      sections: [
        (
          heading: 'Account details',
          body:
              'BookMySlot stores your name, email address, and password hash '
              'to sign you in and manage your bookings. Your email is never '
              'sold or shared with other businesses.',
        ),
        (
          heading: 'Bookings and attendance',
          body:
              'We keep your appointment history, check-in status, and '
              'attendance records so you and your service provider can '
              'manage upcoming visits.',
        ),
        (
          heading: 'QR tokens',
          body:
              'Each confirmed booking gets a unique QR token used only for '
              'check-in. Treat your QR ticket like a boarding pass and avoid '
              'sharing it publicly.',
        ),
        (
          heading: 'Video sessions',
          body:
              'Online sessions open a private Jitsi room. BookMySlot shares '
              'the room link only with you and the business for that '
              'appointment and does not record your call.',
        ),
      ],
    );
  }
}

class _TermsPage extends StatelessWidget {
  const _TermsPage();

  @override
  Widget build(BuildContext context) {
    return const _PolicyPage(
      title: 'Terms & Conditions',
      sections: [
        (
          heading: 'Bookings',
          body:
              'All appointment slots are first-come, first-served. A booking '
              'is confirmed only after it appears under My Bookings.',
        ),
        (
          heading: 'Cancellations',
          body:
              'You can cancel a confirmed booking from My Bookings. '
              'Cancelling releases the slot for other customers and cannot be '
              'undone from the app.',
        ),
        (
          heading: 'Attendance',
          body:
              'Please arrive on time and show your QR ticket for check-in. '
              'Missed appointments may be marked as a no-show by the '
              'business. Online sessions unlock 5 minutes before start time.',
        ),
      ],
    );
  }
}
