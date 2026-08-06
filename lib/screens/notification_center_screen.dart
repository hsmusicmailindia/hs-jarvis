import 'package:flutter/material.dart';

import '../app.dart';
import '../models/smart_notification.dart';
import '../services/smart_notification_service.dart';
import '../theme/app_theme.dart';
import 'session_history_screen.dart';
import 'student_dashboard_screen.dart';
import 'voice_coach_screen.dart';

class NotificationCenterScreen extends StatelessWidget {
  const NotificationCenterScreen({super.key});

  Future<void> _showResult(
    BuildContext context,
    Future<ReminderActionResult> action,
  ) async {
    final result = await action;
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success
              ? AppColors.surfaceLight
              : AppColors.darkRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _chooseTime(
    BuildContext context,
    SmartNotificationService service,
  ) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: service.settings.hour,
        minute: service.settings.minute,
      ),
      helpText: 'CHOOSE PRACTICE REMINDER TIME',
    );
    if (selected == null || !context.mounted) return;
    await _showResult(
      context,
      service.updateSettings(hour: selected.hour, minute: selected.minute),
    );
  }

  Future<void> _openItem(
    BuildContext context,
    SmartNotificationService service,
    SmartNotificationItem item,
  ) async {
    await service.markRead(item.id);
    if (!context.mounted) return;
    final Widget? destination = switch (item.destination) {
      SmartNotificationDestination.learningPlan =>
        const StudentDashboardScreen(),
      SmartNotificationDestination.voiceCoach => const VoiceCoachScreen(),
      SmartNotificationDestination.progress => const SessionHistoryScreen(),
      SmartNotificationDestination.none => null,
    };
    if (destination != null) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => destination));
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = NotificationScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _NotificationBackground()),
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
                    46,
                  ),
                  children: [
                    _Header(
                      unreadCount: service.unreadCount,
                      onMarkAll: service.unreadCount == 0
                          ? null
                          : service.markAllRead,
                    ),
                    const SizedBox(height: 22),
                    _ReminderHero(service: service),
                    const SizedBox(height: 28),
                    _SectionHeading(
                      title: 'Smart inbox',
                      subtitle: service.unreadCount == 0
                          ? 'You are all caught up'
                          : '${service.unreadCount} new update${service.unreadCount == 1 ? '' : 's'} for you',
                    ),
                    const SizedBox(height: 13),
                    ...service.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: _NotificationCard(
                          item: item,
                          onTap: () => _openItem(context, service, item),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _SectionHeading(
                      title: 'Reminder settings',
                      subtitle: 'Your plan, your time, your control',
                    ),
                    const SizedBox(height: 13),
                    _SettingsCard(
                      service: service,
                      onEnabled: (value) => _showResult(
                        context,
                        service.updateSettings(enabled: value),
                      ),
                      onTime: () => _chooseTime(context, service),
                      onSound: (value) => _showResult(
                        context,
                        service.updateSettings(soundEnabled: value),
                      ),
                      onNudges: (value) => _showResult(
                        context,
                        service.updateSettings(smartNudges: value),
                      ),
                      onStreak: (value) => _showResult(
                        context,
                        service.updateSettings(streakProtection: value),
                      ),
                      onTest: () =>
                          _showResult(context, service.sendTestReminder()),
                    ),
                    const SizedBox(height: 14),
                    const _PrivacyNotice(),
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

class _Header extends StatelessWidget {
  const _Header({required this.unreadCount, required this.onMarkAll});

  final int unreadCount;
  final Future<void> Function()? onMarkAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SMART NOTIFICATIONS',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.45,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Notifications',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onMarkAll,
          child: Text(
            unreadCount == 0 ? 'All read' : 'Mark all read',
            style: const TextStyle(fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _ReminderHero extends StatelessWidget {
  const _ReminderHero({required this.service});

  final SmartNotificationService service;

  @override
  Widget build(BuildContext context) {
    final enabled = service.settings.enabled;
    return Container(
      padding: const EdgeInsets.all(23),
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
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      enabled ? 'REMINDERS ACTIVE' : 'REMINDERS PAUSED',
                      style: const TextStyle(
                        color: Color(0xFFFFD1D4),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      enabled ? service.settings.timeLabel : 'Stay in rhythm',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Text(
            enabled
                ? '${service.scheduleDaysLabel} • ${service.pendingCount} weekly alert${service.pendingCount == 1 ? '' : 's'} scheduled'
                : 'Choose a time below and HS MUSIC AI will gently bring you back to your personal plan.',
            style: const TextStyle(
              color: Color(0xFFFFE2E4),
              fontSize: 12,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final SmartNotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = _typeData(item.type);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: item.isRead
                ? AppColors.surface
                : AppColors.primaryRed.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: item.isRead
                  ? AppColors.border
                  : AppColors.primaryRed.withValues(alpha: 0.42),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: data.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(data.icon, color: data.color, size: 23),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (!item.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.brightRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.message,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _relativeTime(item.createdAt),
                      style: TextStyle(
                        color: data.color,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.destination != SmartNotificationDestination.none)
                const Padding(
                  padding: EdgeInsets.only(left: 6, top: 14),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  _TypeData _typeData(SmartNotificationType type) {
    return switch (type) {
      SmartNotificationType.practice => const _TypeData(
        Icons.play_circle_fill_rounded,
        AppColors.brightRed,
      ),
      SmartNotificationType.streak => const _TypeData(
        Icons.local_fire_department_rounded,
        AppColors.warning,
      ),
      SmartNotificationType.insight => const _TypeData(
        Icons.auto_awesome_rounded,
        Color(0xFFB495FF),
      ),
      SmartNotificationType.achievement => const _TypeData(
        Icons.emoji_events_rounded,
        AppColors.success,
      ),
      SmartNotificationType.system => const _TypeData(
        Icons.settings_suggest_rounded,
        AppColors.textPrimary,
      ),
    };
  }

  String _relativeTime(DateTime createdAt) {
    final difference = DateTime.now().difference(createdAt);
    if (difference.inMinutes < 2) return 'JUST NOW';
    if (difference.inMinutes < 60) return '${difference.inMinutes} MIN AGO';
    if (difference.inHours < 24) return '${difference.inHours} HR AGO';
    return '${difference.inDays} DAY${difference.inDays == 1 ? '' : 'S'} AGO';
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.service,
    required this.onEnabled,
    required this.onTime,
    required this.onSound,
    required this.onNudges,
    required this.onStreak,
    required this.onTest,
  });

  final SmartNotificationService service;
  final ValueChanged<bool> onEnabled;
  final VoidCallback onTime;
  final ValueChanged<bool> onSound;
  final ValueChanged<bool> onNudges;
  final ValueChanged<bool> onStreak;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final settings = service.settings;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _ToggleRow(
            icon: Icons.notifications_active_rounded,
            title: 'Practice reminders',
            subtitle: 'Alert me on my planned practice days',
            value: settings.enabled,
            onChanged: onEnabled,
          ),
          const Divider(height: 25),
          _ActionRow(
            icon: Icons.schedule_rounded,
            title: 'Reminder time',
            subtitle: '${settings.timeLabel} • ${service.scheduleDaysLabel}',
            value: settings.timeLabel,
            onTap: onTime,
          ),
          const Divider(height: 25),
          _ToggleRow(
            icon: Icons.volume_up_rounded,
            title: 'Sound & vibration',
            subtitle: 'Use the phone’s notification alert',
            value: settings.soundEnabled,
            onChanged: settings.enabled ? onSound : null,
          ),
          const Divider(height: 25),
          _ToggleRow(
            icon: Icons.auto_awesome_rounded,
            title: 'AI coach nudges',
            subtitle: 'Personal focus and weekly progress updates',
            value: settings.smartNudges,
            onChanged: onNudges,
          ),
          const Divider(height: 25),
          _ToggleRow(
            icon: Icons.local_fire_department_rounded,
            title: 'Streak protection',
            subtitle: 'Warn me before I lose practice momentum',
            value: settings.streakProtection,
            onChanged: onStreak,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: settings.enabled ? onTest : null,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Send test reminder'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _SettingIcon(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: AppColors.primaryRed,
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            _SettingIcon(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 39,
      height: 39,
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: AppColors.brightRed, size: 20),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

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
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
      ],
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          color: AppColors.textSecondary,
          size: 16,
        ),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Practice reminders are scheduled privately on this device. You can change or stop them anytime.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationBackground extends StatelessWidget {
  const _NotificationBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF120405), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Align(
        alignment: const Alignment(1.15, -0.9),
        child: Container(
          width: 230,
          height: 230,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryRed.withValues(alpha: 0.06),
          ),
        ),
      ),
    );
  }
}

class _TypeData {
  const _TypeData(this.icon, this.color);

  final IconData icon;
  final Color color;
}
