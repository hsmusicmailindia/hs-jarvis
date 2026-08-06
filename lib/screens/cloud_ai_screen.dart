import 'package:flutter/material.dart';

import '../app.dart';
import '../models/cloud_ai.dart';
import '../models/cloud_sync.dart';
import '../services/cloud_ai_service.dart';
import '../services/cloud_sync_service.dart';
import '../services/student_auth_service.dart';
import '../theme/app_theme.dart';
import 'student_account_screen.dart';

class CloudAiScreen extends StatelessWidget {
  const CloudAiScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: initialTab.clamp(0, 3),
      child: Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cloud AI'),
              Text(
                'SECURE MUSIC PROGRESS',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.person_rounded), text: 'Account'),
              Tab(icon: Icon(Icons.cloud_upload_rounded), text: 'Backup'),
              Tab(icon: Icon(Icons.devices_rounded), text: 'Devices'),
              Tab(icon: Icon(Icons.workspace_premium_rounded), text: 'Premium'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_AccountTab(), _BackupTab(), _DevicesTab(), _PremiumTab()],
        ),
      ),
    );
  }
}

class _AccountTab extends StatelessWidget {
  const _AccountTab();

  @override
  Widget build(BuildContext context) {
    final auth = StudentAuthScope.of(context);
    final cloudAi = CloudAiScope.of(context);
    final profile = auth.profile;
    return _CloudPage(
      children: [
        _HeroCard(
          icon: auth.canCloudSync
              ? Icons.cloud_done_rounded
              : Icons.person_rounded,
          eyebrow: auth.canCloudSync ? 'CLOUD CONNECTED' : 'ACCOUNT STATUS',
          title: profile?.fullName ?? 'Protect your music journey',
          subtitle: profile == null
              ? 'Create one account for backup, device sync and Premium access.'
              : auth.accountModeLabel,
        ),
        _SectionCard(
          title: 'Login & identity',
          subtitle: profile == null
              ? 'You are currently using guest mode.'
              : profile.email,
          child: Column(
            children: [
              _StatusRow(
                icon: Icons.account_circle_rounded,
                label: 'Student account',
                value: profile == null ? 'Not signed in' : 'Signed in',
                positive: profile != null,
              ),
              const Divider(height: 28),
              _StatusRow(
                icon: Icons.lock_rounded,
                label: 'Secure cloud session',
                value: auth.canCloudSync ? 'Connected' : 'Not connected',
                positive: auth.canCloudSync,
              ),
              const Divider(height: 28),
              _StatusRow(
                icon: Icons.workspace_premium_rounded,
                label: 'Current access',
                value: cloudAi.entitlement.status.label,
                positive: cloudAi.isPremium,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StudentAccountScreen(),
                    ),
                  ),
                  icon: Icon(
                    profile == null
                        ? Icons.login_rounded
                        : Icons.manage_accounts,
                  ),
                  label: Text(
                    profile == null
                        ? 'Login or create account'
                        : 'Manage account',
                  ),
                ),
              ),
            ],
          ),
        ),
        const _InfoCard(
          icon: Icons.shield_rounded,
          title: 'Offline-first protection',
          text:
              'Your work stays saved on this phone. A secure cloud session adds encrypted transport, backup and cross-device restore.',
        ),
      ],
    );
  }
}

class _BackupTab extends StatelessWidget {
  const _BackupTab();

  void _message(BuildContext context, String message, {required bool success}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success
              ? const Color(0xFF153E2A)
              : AppColors.darkRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _backup(
    BuildContext context,
    StudentAuthService auth,
    CloudSyncService sync,
  ) async {
    final result = auth.isSignedIn
        ? await sync.syncNow()
        : await sync.saveDeviceBackup();
    if (!context.mounted) return;
    if (result.requiresDecision) {
      await _resolveConflict(context, sync);
      return;
    }
    _message(context, result.message, success: result.success);
  }

  Future<void> _resolveConflict(
    BuildContext context,
    CloudSyncService sync,
  ) async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Newer cloud backup found'),
        content: const Text(
          'Choose Restore cloud to use the other device’s data, or Keep this device to replace the cloud backup with this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('restore'),
            child: const Text('Restore cloud'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop('upload'),
            child: const Text('Keep this device'),
          ),
        ],
      ),
    );
    if (action == null || !context.mounted) return;
    final result = action == 'restore'
        ? await sync.restoreFromCloud()
        : await sync.syncNow(overwriteNewerCloud: true);
    if (!context.mounted) return;
    _message(context, result.message, success: result.success);
  }

  Future<void> _restore(BuildContext context, CloudSyncService sync) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore cloud backup?'),
        content: const Text(
          'Cloud data will replace the synced practice and studio data on this phone. A local backup will remain available.',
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
    if (!context.mounted) return;
    _message(context, result.message, success: result.success);
  }

  @override
  Widget build(BuildContext context) {
    final auth = StudentAuthScope.of(context);
    final sync = CloudSyncScope.of(context);
    final cloudAi = CloudAiScope.of(context);
    return _CloudPage(
      children: [
        _HeroCard(
          icon: _statusIcon(sync.status),
          eyebrow: 'BACKUP STATUS',
          title: sync.statusLabel,
          subtitle: 'Last cloud sync: ${sync.lastSyncLabel}',
        ),
        _SectionCard(
          title: 'Automatic cloud backup',
          subtitle: auth.canCloudSync
              ? 'Changes sync after a short delay.'
              : 'Device backup works now; cloud activates after secure login setup.',
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: cloudAi.autoBackupEnabled,
            onChanged: cloudAi.setAutoBackup,
            title: const Text('Auto backup'),
            subtitle: const Text('Keep progress current across your devices'),
            secondary: const Icon(Icons.autorenew_rounded),
          ),
        ),
        _SectionCard(
          title: 'Backup controls',
          subtitle: 'Manual actions always require your confirmation.',
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: sync.isBusy
                      ? null
                      : () => _backup(context, auth, sync),
                  icon: const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    auth.canCloudSync ? 'Back up now' : 'Save device backup',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: sync.isBusy || !auth.canCloudSync
                      ? null
                      : () => _restore(context, sync),
                  icon: const Icon(Icons.restore_rounded),
                  label: const Text('Restore from cloud'),
                ),
              ),
            ],
          ),
        ),
        const _InfoCard(
          icon: Icons.rule_rounded,
          title: 'Conflict-safe sync',
          text:
              'If another device has a newer backup, HS MUSIC AI pauses and asks which copy you want to keep.',
        ),
      ],
    );
  }

  IconData _statusIcon(CloudSyncStatus status) => switch (status) {
    CloudSyncStatus.synced => Icons.cloud_done_rounded,
    CloudSyncStatus.syncing || CloudSyncStatus.restoring => Icons.sync_rounded,
    CloudSyncStatus.error => Icons.cloud_off_rounded,
    _ => Icons.backup_rounded,
  };
}

class _DevicesTab extends StatelessWidget {
  const _DevicesTab();

  Future<void> _rename(BuildContext context, CloudAiService service) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDeviceDialog(initialName: service.deviceName),
    );
    if (name != null) await service.renameDevice(name);
  }

  @override
  Widget build(BuildContext context) {
    final service = CloudAiScope.of(context);
    final auth = StudentAuthScope.of(context);
    return _CloudPage(
      children: [
        _HeroCard(
          icon: Icons.devices_rounded,
          eyebrow: 'CROSS-DEVICE SYNC',
          title:
              '${service.devices.length} known device${service.devices.length == 1 ? '' : 's'}',
          subtitle: auth.canCloudSync
              ? 'Signed-in devices meet through your latest secure backup.'
              : 'Connect a cloud account to restore progress on another phone.',
        ),
        _SectionCard(
          title: 'This device',
          subtitle: 'Give it a name you will recognize.',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryRed,
              child: Icon(Icons.phone_android_rounded, color: AppColors.white),
            ),
            title: Text(service.deviceName),
            subtitle: const Text('Current device'),
            trailing: IconButton(
              tooltip: 'Rename device',
              onPressed: () => _rename(context, service),
              icon: const Icon(Icons.edit_rounded),
            ),
          ),
        ),
        _SectionCard(
          title: 'Known devices',
          subtitle: 'Updated whenever a device joins the same backup.',
          child: Column(
            children: [
              for (var index = 0; index < service.devices.length; index++) ...[
                _DeviceTile(
                  device: service.devices[index],
                  current: service.devices[index].id == service.deviceId,
                ),
                if (index != service.devices.length - 1)
                  const Divider(height: 22),
              ],
            ],
          ),
        ),
        const _InfoCard(
          icon: Icons.info_outline_rounded,
          title: 'Move to a new phone',
          text:
              'Install the app, sign in with the same cloud account, open Backup and choose Restore from cloud.',
        ),
      ],
    );
  }
}

class _RenameDeviceDialog extends StatefulWidget {
  const _RenameDeviceDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDeviceDialog> createState() => _RenameDeviceDialogState();
}

class _RenameDeviceDialogState extends State<_RenameDeviceDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = _controller.text.trim().length >= 2;
    return AlertDialog(
      title: const Text('Name this device'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(hintText: 'Example: Riya’s phone'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _PremiumTab extends StatelessWidget {
  const _PremiumTab();

  void _message(BuildContext context, CloudAiActionResult result) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success
              ? const Color(0xFF153E2A)
              : AppColors.darkRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _trial(BuildContext context, CloudAiService service) async {
    final result = await service.startTrial();
    if (context.mounted) _message(context, result);
  }

  Future<void> _verify(BuildContext context, CloudAiService service) async {
    final result = await service.refreshVerifiedSubscription();
    if (context.mounted) _message(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final service = CloudAiScope.of(context);
    final entitlement = service.entitlement;
    final statusText = entitlement.status == CloudEntitlementStatus.trial
        ? '${service.trialDaysRemaining} trial days remaining'
        : entitlement.status.label;
    return _CloudPage(
      children: [
        _HeroCard(
          icon: Icons.workspace_premium_rounded,
          eyebrow: entitlement.serverVerified
              ? 'STORE VERIFIED'
              : 'ARTIST ACCESS',
          title: entitlement.plan.title,
          subtitle: statusText,
        ),
        const _SectionCard(
          title: 'Premium includes',
          subtitle: 'One subscription for the complete music ecosystem.',
          child: Column(
            children: [
              _FeatureRow('Cloud backup on all signed-in devices'),
              _FeatureRow('Premium instrument and studio packs'),
              _FeatureRow('Advanced Artist Score AI reports'),
              _FeatureRow('Full learning and export features'),
            ],
          ),
        ),
        _PlanCard(plan: CloudPlan.premiumMonthly, service: service),
        _PlanCard(plan: CloudPlan.premiumYearly, service: service),
        if (!service.isPremium)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: service.canStartTrial
                  ? () => _trial(context, service)
                  : null,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(
                service.canStartTrial
                    ? 'Start free 7-day trial'
                    : 'Trial already used',
              ),
            ),
          ),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: service.isBusy ? null : () => _verify(context, service),
            icon: const Icon(Icons.verified_user_rounded),
            label: const Text('Restore / verify purchase'),
          ),
        ),
        _InfoCard(
          icon: Icons.receipt_long_rounded,
          title: service.checkoutPending
              ? 'Plan selected for checkout'
              : 'Protected purchase flow',
          text:
              'Paid Premium activates only after Play Store or App Store verification. This build does not create fake paid access.',
        ),
      ],
    );
  }
}

class _CloudPage extends StatelessWidget {
  const _CloudPage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 42),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, index) => children[index],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [AppColors.brightRed, AppColors.darkRed],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Icon(icon, color: AppColors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    color: Color(0xFFFFD3D6),
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFFFE8EA),
                    fontSize: 12,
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.positive,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
        Text(
          value,
          style: TextStyle(
            color: positive ? AppColors.success : AppColors.warning,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brightRed),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device, required this.current});

  final CloudDeviceRecord device;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final local = device.lastSeenAt.toLocal();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        current ? Icons.phone_android_rounded : Icons.devices_other_rounded,
        color: current ? AppColors.brightRed : AppColors.textSecondary,
      ),
      title: Text(device.name),
      subtitle: Text(
        current
            ? 'This device'
            : 'Seen ${local.day}/${local.month}/${local.year}',
      ),
      trailing: current
          ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
          : null,
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.service});

  final CloudPlan plan;
  final CloudAiService service;

  @override
  Widget build(BuildContext context) {
    final selected = service.selectedPlan == plan;
    return InkWell(
      onTap: () => service.selectPlan(plan),
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryRed.withValues(alpha: 0.12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.brightRed : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.brightRed : AppColors.textSecondary,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    plan.billingLabel,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            if (plan == CloudPlan.premiumYearly)
              const Text(
                'BEST VALUE',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
