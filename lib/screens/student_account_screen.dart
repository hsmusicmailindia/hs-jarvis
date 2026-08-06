import 'package:flutter/material.dart';

import '../app.dart';
import '../models/student_profile.dart';
import '../services/cloud_sync_service.dart';
import '../services/progress_service.dart';
import '../services/student_auth_service.dart';
import '../theme/app_theme.dart';

class StudentAccountScreen extends StatefulWidget {
  const StudentAccountScreen({super.key});

  @override
  State<StudentAccountScreen> createState() => _StudentAccountScreenState();
}

class _StudentAccountScreenState extends State<StudentAccountScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _createMode = false;
  bool _obscurePassword = true;
  String _course = StudentProfile.courseOptions.first;
  String _branch = StudentProfile.branchOptions.first;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit(StudentAuthService auth, CloudSyncService sync) async {
    FocusScope.of(context).unfocus();
    final result = _createMode
        ? await auth.createAccount(
            fullName: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
            phone: _phoneController.text,
            course: _course,
            branch: _branch,
          )
        : await auth.signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    if (!mounted) return;
    if (result.success && auth.isSignedIn) {
      await sync.saveDeviceBackup();
    }
    if (!mounted) return;
    _showMessage(result.message, success: result.success);
  }

  void _showMessage(String message, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? const Color(0xFF153E2A) : AppColors.darkRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = StudentAuthScope.of(context);
    final sync = CloudSyncScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _AccountBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth >= 900
                    ? 42.0
                    : 20.0;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    18,
                    horizontalPadding,
                    42,
                  ),
                  children: [
                    _AccountHeader(signedIn: auth.isSignedIn),
                    const SizedBox(height: 24),
                    if (auth.isSignedIn)
                      _SignedInAccount(
                        auth: auth,
                        sync: sync,
                        onMessage: _showMessage,
                      )
                    else
                      _AuthForm(
                        auth: auth,
                        createMode: _createMode,
                        obscurePassword: _obscurePassword,
                        nameController: _nameController,
                        emailController: _emailController,
                        passwordController: _passwordController,
                        phoneController: _phoneController,
                        course: _course,
                        branch: _branch,
                        onModeChanged: (createMode) {
                          setState(() => _createMode = createMode);
                        },
                        onPasswordVisibilityChanged: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                        onCourseChanged: (value) {
                          if (value != null) setState(() => _course = value);
                        },
                        onBranchChanged: (value) {
                          if (value != null) setState(() => _branch = value);
                        },
                        onSubmit: () => _submit(auth, sync),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.signedIn});

  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'HS MUSIC STUDENT',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                signedIn ? 'Account & Sync' : 'Student Login',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primaryRed,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            signedIn ? Icons.cloud_done_rounded : Icons.lock_outline_rounded,
            color: AppColors.white,
          ),
        ),
      ],
    );
  }
}

class _AuthForm extends StatelessWidget {
  const _AuthForm({
    required this.auth,
    required this.createMode,
    required this.obscurePassword,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.phoneController,
    required this.course,
    required this.branch,
    required this.onModeChanged,
    required this.onPasswordVisibilityChanged,
    required this.onCourseChanged,
    required this.onBranchChanged,
    required this.onSubmit,
  });

  final StudentAuthService auth;
  final bool createMode;
  final bool obscurePassword;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController phoneController;
  final String course;
  final String branch;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onPasswordVisibilityChanged;
  final ValueChanged<String?> onCourseChanged;
  final ValueChanged<String?> onBranchChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          children: [
            _CloudModeBanner(auth: auth),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(21),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AuthModeSwitch(
                    createMode: createMode,
                    onChanged: onModeChanged,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    createMode ? 'Create student account' : 'Welcome back',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    createMode
                        ? 'Save your progress and prepare it for secure multi-device sync.'
                        : 'Continue your personal HS MUSIC AI journey.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (createMode) ...[
                    _AccountTextField(
                      controller: nameController,
                      label: 'Student full name',
                      icon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _AccountTextField(
                    controller: emailController,
                    label: 'Email address',
                    icon: Icons.alternate_email_rounded,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _AccountTextField(
                    controller: passwordController,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscureText: obscurePassword,
                    suffixIcon: IconButton(
                      onPressed: onPasswordVisibilityChanged,
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  if (createMode) ...[
                    const SizedBox(height: 12),
                    _AccountTextField(
                      controller: phoneController,
                      label: 'Phone number (optional)',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _AccountDropdown(
                      value: course,
                      label: 'Course',
                      icon: Icons.music_note_rounded,
                      options: StudentProfile.courseOptions,
                      onChanged: onCourseChanged,
                    ),
                    const SizedBox(height: 12),
                    _AccountDropdown(
                      value: branch,
                      label: 'Branch',
                      icon: Icons.location_on_outlined,
                      options: StudentProfile.branchOptions,
                      onChanged: onBranchChanged,
                    ),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: auth.isBusy ? null : onSubmit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        backgroundColor: AppColors.primaryRed,
                      ),
                      icon: auth.isBusy
                          ? const SizedBox.square(
                              dimension: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Icon(
                              createMode
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.login_rounded,
                            ),
                      label: Text(
                        auth.isBusy
                            ? 'Please wait...'
                            : createMode
                            ? 'Create account'
                            : 'Sign in',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const _SecurityNote(),
          ],
        ),
      ),
    );
  }
}

class _CloudModeBanner extends StatelessWidget {
  const _CloudModeBanner({required this.auth});

  final StudentAuthService auth;

  @override
  Widget build(BuildContext context) {
    final cloud = auth.cloudEnabled;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cloud
            ? const Color(0xFF0F2E24)
            : AppColors.primaryRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cloud
              ? const Color(0xFF257B5D)
              : AppColors.primaryRed.withValues(alpha: 0.26),
        ),
      ),
      child: Row(
        children: [
          Icon(
            cloud ? Icons.cloud_done_rounded : Icons.phone_android_rounded,
            color: cloud ? const Color(0xFF4ED3A0) : AppColors.brightRed,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cloud ? 'SECURE CLOUD MODE' : 'DEVICE MODE',
                  style: TextStyle(
                    color: cloud
                        ? const Color(0xFF4ED3A0)
                        : AppColors.brightRed,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  cloud
                      ? 'Login and multi-device sync are connected.'
                      : 'Account and backup work locally; cloud setup can be added later.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthModeSwitch extends StatelessWidget {
  const _AuthModeSwitch({required this.createMode, required this.onChanged});

  final bool createMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              label: 'Sign in',
              selected: !createMode,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ModeButton(
              label: 'Create account',
              selected: createMode,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryRed : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.white : AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _AccountTextField extends StatelessWidget {
  const _AccountTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textCapitalization: textCapitalization,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

class _AccountDropdown extends StatelessWidget {
  const _AccountDropdown({
    required this.value,
    required this.label,
    required this.icon,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final String label;
  final IconData icon;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      dropdownColor: AppColors.surfaceLight,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      items: options
          .map((option) => DropdownMenuItem(value: option, child: Text(option)))
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined, color: AppColors.brightRed),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Passwords are never stored as readable text. Cloud accounts are protected by user-specific database access rules.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignedInAccount extends StatelessWidget {
  const _SignedInAccount({
    required this.auth,
    required this.sync,
    required this.onMessage,
  });

  final StudentAuthService auth;
  final CloudSyncService sync;
  final void Function(String message, {required bool success}) onMessage;

  Future<void> _syncNow() async {
    final result = await sync.syncNow();
    onMessage(result.message, success: result.success);
  }

  Future<void> _restore(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore cloud backup?'),
        content: const Text(
          'This will replace practice sessions, verified score events and coach settings on this device with the cloud backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await sync.restoreFromCloud();
    onMessage(result.message, success: result.success);
  }

  Future<void> _editProfile(BuildContext context) async {
    final result = await showModalBottomSheet<AuthActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(auth: auth, profile: auth.profile!),
    );
    if (result != null) {
      onMessage(result.message, success: result.success);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your practice data will remain safely saved on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final profile = auth.profile!;
    final progress = ProgressScope.of(context);

    return Column(
      children: [
        _ProfileHero(profile: profile, auth: auth),
        const SizedBox(height: 14),
        _AccountMetricGrid(progress: progress),
        const SizedBox(height: 26),
        const _AccountSectionHeading(
          title: 'Student profile',
          subtitle: 'Your HS MUSIC learning identity',
        ),
        const SizedBox(height: 12),
        _ProfileDetailsCard(
          profile: profile,
          onEdit: () => _editProfile(context),
        ),
        const SizedBox(height: 26),
        const _AccountSectionHeading(
          title: 'Backup & sync',
          subtitle: 'Protect your progress across devices',
        ),
        const SizedBox(height: 12),
        _SyncManagementCard(
          auth: auth,
          sync: sync,
          onSync: _syncNow,
          onRestore: () => _restore(context),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: auth.isBusy ? null : () => _signOut(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
        ),
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.profile, required this.auth});

  final StudentProfile profile;
  final StudentAuthService auth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [
            AppColors.brightRed,
            AppColors.primaryRed,
            AppColors.darkRed,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          final avatar = Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.45),
                width: 2,
              ),
            ),
            child: Text(
              profile.initials,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 29,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
          final details = Column(
            crossAxisAlignment: compact
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName,
                textAlign: compact ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${profile.course} • ${profile.branch}',
                textAlign: compact ? TextAlign.center : TextAlign.start,
                style: const TextStyle(color: Color(0xFFFFD3D6), fontSize: 11),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      auth.canCloudSync
                          ? Icons.cloud_done_rounded
                          : Icons.phone_android_rounded,
                      color: AppColors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      auth.accountModeLabel.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              children: [avatar, const SizedBox(height: 18), details],
            );
          }
          return Row(
            children: [
              avatar,
              const SizedBox(width: 22),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

class _AccountMetricGrid extends StatelessWidget {
  const _AccountMetricGrid({required this.progress});

  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: 3,
          crossAxisSpacing: 9,
          mainAxisSpacing: 9,
          childAspectRatio: constraints.maxWidth >= 620 ? 1.65 : 0.82,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _AccountMetric(
              icon: Icons.mic_rounded,
              value: '${progress.completedSessions}',
              label: 'Sessions',
            ),
            _AccountMetric(
              icon: Icons.timer_outlined,
              value: '${progress.totalPracticeMinutes}',
              label: 'Minutes',
            ),
            _AccountMetric(
              icon: Icons.bolt_rounded,
              value: '${progress.totalXp}',
              label: 'Total XP',
            ),
          ],
        );
      },
    );
  }
}

class _AccountMetric extends StatelessWidget {
  const _AccountMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountSectionHeading extends StatelessWidget {
  const _AccountSectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  const _ProfileDetailsCard({required this.profile, required this.onEdit});

  final StudentProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _ProfileRow(
            icon: Icons.alternate_email_rounded,
            label: 'Email',
            value: profile.email,
          ),
          const Divider(height: 25, color: AppColors.border),
          _ProfileRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: profile.phone.isEmpty ? 'Not added' : profile.phone,
          ),
          const Divider(height: 25, color: AppColors.border),
          _ProfileRow(
            icon: Icons.music_note_rounded,
            label: 'Course',
            value: profile.course,
          ),
          const Divider(height: 25, color: AppColors.border),
          _ProfileRow(
            icon: Icons.location_on_outlined,
            label: 'Branch',
            value: profile.branch,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit profile'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.brightRed, size: 21),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SyncManagementCard extends StatelessWidget {
  const _SyncManagementCard({
    required this.auth,
    required this.sync,
    required this.onSync,
    required this.onRestore,
  });

  final StudentAuthService auth;
  final CloudSyncService sync;
  final VoidCallback onSync;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final cloud = auth.canCloudSync;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  cloud ? Icons.cloud_done_rounded : Icons.save_rounded,
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sync.statusLabel,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cloud
                          ? 'Last sync: ${sync.lastSyncLabel}'
                          : 'Cloud connection is not configured yet.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              if (sync.isBusy)
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  cloud ? Icons.verified_rounded : Icons.phone_android_rounded,
                  color: AppColors.brightRed,
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            cloud
                ? 'Sessions, verified Artist Score data and Voice Coach settings can sync securely across devices.'
                : 'Your latest sessions and settings are backed up on this phone. Add free Supabase keys later for multi-device sync.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: sync.isBusy ? null : onSync,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: Icon(cloud ? Icons.sync_rounded : Icons.save_rounded),
                  label: Text(cloud ? 'Sync now' : 'Save backup'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: !cloud || sync.isBusy ? null : onRestore,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: const Text('Restore'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.auth, required this.profile});

  final StudentAuthService auth;
  final StudentProfile profile;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _course;
  late String _branch;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _phoneController = TextEditingController(text: widget.profile.phone);
    _course = widget.profile.course;
    _branch = widget.profile.branch;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final result = await widget.auth.updateProfile(
      fullName: _nameController.text,
      phone: _phoneController.text,
      course: _course,
      branch: _branch,
    );
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 46,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Edit student profile',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 18),
                _AccountTextField(
                  controller: _nameController,
                  label: 'Student full name',
                  icon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                _AccountTextField(
                  controller: _phoneController,
                  label: 'Phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                _AccountDropdown(
                  value: _course,
                  label: 'Course',
                  icon: Icons.music_note_rounded,
                  options: StudentProfile.courseOptions,
                  onChanged: (value) {
                    if (value != null) setState(() => _course = value);
                  },
                ),
                const SizedBox(height: 12),
                _AccountDropdown(
                  value: _branch,
                  label: 'Branch',
                  icon: Icons.location_on_outlined,
                  options: StudentProfile.branchOptions,
                  onChanged: (value) {
                    if (value != null) setState(() => _branch = value);
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: widget.auth.isBusy ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountBackground extends StatelessWidget {
  const _AccountBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF090909), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CustomPaint(painter: _AccountGlowPainter()),
    );
  }
}

class _AccountGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.primaryRed.withValues(alpha: 0.14),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.85, size.height * 0.08),
              radius: size.width * 0.72,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.08),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
