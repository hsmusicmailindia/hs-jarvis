import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/stage_hub.dart';
import '../models/student_profile.dart';
import '../services/stage_hub_service.dart';
import '../theme/app_theme.dart';
import 'student_account_screen.dart';

class StageHubScreen extends StatefulWidget {
  const StageHubScreen({super.key});

  @override
  State<StageHubScreen> createState() => _StageHubScreenState();
}

class _StageHubScreenState extends State<StageHubScreen> {
  int _tab = 0;

  void _message(String text, bool success) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: success ? AppColors.surfaceLight : AppColors.darkRed,
        ),
      );
  }

  Future<void> _createEvent(StageHubService service) async {
    final result = await showModalBottomSheet<StageHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EventEditorSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  Future<void> _register(StageHubService service, StageHubEvent event) async {
    final profile = StudentAuthScope.of(context).profile;
    final result = await showModalBottomSheet<StageHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _RegistrationSheet(service: service, event: event, profile: profile),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
    if (result.success) setState(() => _tab = 1);
  }

  @override
  Widget build(BuildContext context) {
    final service = StageHubScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _StageBackground()),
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
                    44,
                  ),
                  children: [
                    const _StageHeader(),
                    const SizedBox(height: 20),
                    _StageHero(service: service),
                    const SizedBox(height: 16),
                    _StageTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 22),
                    if (profile == null && _tab != 2) ...[
                      _ProfileNotice(
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StudentAccountScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_tab == 0)
                      _EventsTab(
                        service: service,
                        onRegister: (event) => _register(service, event),
                      )
                    else if (_tab == 1)
                      _MyStageTab(service: service, onMessage: _message)
                    else
                      _ManageStageTab(
                        service: service,
                        onAdd: () => _createEvent(service),
                        onMessage: _message,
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

class _StageHeader extends StatelessWidget {
  const _StageHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: () => Navigator.maybePop(context),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PHASE 4.6 • LIVE PERFORMANCE',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'BlueMoon Stage Hub',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.emoji_events_rounded,
            color: AppColors.brightRed,
          ),
        ),
      ],
    );
  }
}

class _StageHero extends StatelessWidget {
  const _StageHero({required this.service});

  final StageHubService service;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF5B0212), AppColors.primaryRed, Color(0xFF220006)],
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
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
              SizedBox(width: 9),
              Text(
                'FROM RIYAZ TO REAL STAGE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Text(
            'Prepare your performance.\nEarn verified stage proof.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 1.05,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroMetric(
                value: '${service.activeEventCount}',
                label: 'OPEN EVENTS',
              ),
              const SizedBox(width: 8),
              _HeroMetric(
                value: '${service.registrationCount}',
                label: 'REGISTERED',
              ),
              const SizedBox(width: 8),
              _HeroMetric(
                value: '${service.stageArtistPoints}',
                label: 'STAGE POINTS',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFFFD4D7),
                fontSize: 6,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageTabs extends StatelessWidget {
  const _StageTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (Icons.event_available_rounded, 'Events'),
    (Icons.mic_external_on_rounded, 'My Stage'),
    (Icons.admin_panel_settings_rounded, 'Manage'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_tabs.length, (index) {
        final active = selected == index;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == _tabs.length - 1 ? 0 : 8),
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryRed : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? AppColors.primaryRed : AppColors.border,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _tabs[index].$1,
                      size: 18,
                      color: active ? AppColors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _tabs[index].$2,
                      style: TextStyle(
                        color: active
                            ? AppColors.white
                            : AppColors.textSecondary,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _ProfileNotice extends StatelessWidget {
  const _ProfileNotice({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          const Icon(
            Icons.person_add_alt_1_rounded,
            color: AppColors.brightRed,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Create a student profile before registering so your stage entry has the correct artist details.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
          TextButton(onPressed: onOpen, child: const Text('Open')),
        ],
      ),
    );
  }
}

class _EventsTab extends StatelessWidget {
  const _EventsTab({required this.service, required this.onRegister});

  final StageHubService service;
  final ValueChanged<StageHubEvent> onRegister;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Open stage opportunities',
          subtitle: 'Register for HS MUSIC and BlueMoon performances',
        ),
        const SizedBox(height: 14),
        if (service.activeEvents.isEmpty)
          const _EmptyCard(
            icon: Icons.event_busy_rounded,
            title: 'No event is open yet',
            subtitle: 'Create an event from Manage to open registrations.',
          )
        else
          ...service.activeEvents.map((event) {
            final registration = service.registrationForEvent(event.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _EventCard(
                event: event,
                registeredCount: service.registeredCountFor(event.id),
                registration: registration,
                onRegister: () => onRegister(event),
              ),
            );
          }),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.registeredCount,
    required this.registration,
    required this.onRegister,
  });

  final StageHubEvent event;
  final int registeredCount;
  final StageRegistration? registration;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final full = registeredCount >= event.maxSlots;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: event.type == StageEventType.blueMoon
              ? AppColors.primaryRed.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryRed.withValues(alpha: 0.18),
                  Colors.transparent,
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(23),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primaryRed,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(_eventIcon(event.type), color: AppColors.white),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.type.label.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.brightRed,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        event.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+${event.type.artistPoints} pts',
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _EventDetail(
                  icon: Icons.calendar_today_rounded,
                  text: _dateTimeLabel(event.date),
                ),
                const SizedBox(height: 8),
                _EventDetail(
                  icon: Icons.location_on_outlined,
                  text: '${event.venue} • ${event.branch}',
                ),
                if (event.description.isNotEmpty) ...[
                  const SizedBox(height: 11),
                  Text(
                    event.description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$registeredCount/${event.maxSlots} stage slots',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 9,
                        ),
                      ),
                    ),
                    if (registration != null)
                      _StatusPill(status: registration!.status)
                    else
                      FilledButton.icon(
                        onPressed: full ? null : onRegister,
                        icon: const Icon(Icons.how_to_reg_rounded, size: 17),
                        label: Text(
                          full ? 'Full' : 'Register',
                          style: const TextStyle(fontSize: 9),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventDetail extends StatelessWidget {
  const _EventDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.brightRed),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MyStageTab extends StatelessWidget {
  const _MyStageTab({required this.service, required this.onMessage});

  final StageHubService service;
  final void Function(String text, bool success) onMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'My stage preparation',
          subtitle: 'Complete the checklist before performance day',
        ),
        const SizedBox(height: 14),
        if (service.registrations.isEmpty)
          const _EmptyCard(
            icon: Icons.mic_none_rounded,
            title: 'No stage registration yet',
            subtitle: 'Choose an open event and register your performance.',
          )
        else
          ...service.registrations.map((registration) {
            final event = service.eventById(registration.eventId);
            if (event == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PreparationCard(
                event: event,
                registration: registration,
                onToggle: (itemId) => unawaited(
                  service.togglePreparation(registration.id, itemId),
                ),
                onCancel:
                    registration.status == StageRegistrationStatus.performed ||
                        registration.status == StageRegistrationStatus.cancelled
                    ? null
                    : () async {
                        final result = await service.updateRegistrationStatus(
                          registrationId: registration.id,
                          status: StageRegistrationStatus.cancelled,
                        );
                        onMessage(result.message, result.success);
                      },
              ),
            );
          }),
      ],
    );
  }
}

class _PreparationCard extends StatelessWidget {
  const _PreparationCard({
    required this.event,
    required this.registration,
    required this.onToggle,
    required this.onCancel,
  });

  final StageHubEvent event;
  final StageRegistration registration;
  final ValueChanged<String> onToggle;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final disabled = registration.status == StageRegistrationStatus.cancelled;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(_eventIcon(event.type), color: AppColors.brightRed),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${registration.performanceTitle} • ${registration.performanceType}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: registration.status),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                'STAGE READINESS',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Text(
                '${registration.preparationPercent}%',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: registration.preparationProgress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceLight,
              color: AppColors.primaryRed,
            ),
          ),
          const SizedBox(height: 14),
          ...stagePreparationItems.entries.map((entry) {
            final completed = registration.completedPreparation.contains(
              entry.key,
            );
            return CheckboxListTile(
              value: completed,
              onChanged: disabled ? null : (_) => onToggle(entry.key),
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: AppColors.primaryRed,
              title: Text(
                entry.value,
                style: TextStyle(
                  color: disabled
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                  fontSize: 10,
                  decoration: completed ? TextDecoration.lineThrough : null,
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          _EventDetail(
            icon: Icons.schedule_rounded,
            text: _dateTimeLabel(event.date),
          ),
          const SizedBox(height: 7),
          _EventDetail(
            icon: Icons.music_note_rounded,
            text:
                '${registration.durationMinutes} min • ${registration.trackRequired ? 'Track required' : 'Live / no track'}',
          ),
          if (registration.status == StageRegistrationStatus.performed) ...[
            const SizedBox(height: 13),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFF183D29),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Verified performance • +${event.type.artistPoints} Artist Score points',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF73E6A2),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ] else if (onCancel != null) ...[
            const SizedBox(height: 9),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onCancel,
                child: const Text('Cancel registration'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ManageStageTab extends StatelessWidget {
  const _ManageStageTab({
    required this.service,
    required this.onAdd,
    required this.onMessage,
  });

  final StageHubService service;
  final VoidCallback onAdd;
  final void Function(String text, bool success) onMessage;

  Future<void> _setStatus(
    StageRegistration registration,
    StageRegistrationStatus status,
  ) async {
    final result = await service.updateRegistrationStatus(
      registrationId: registration.id,
      status: status,
    );
    onMessage(result.message, result.success);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TitleWithAction(
          title: 'Stage event manager',
          subtitle: 'Create events and verify completed performances',
          actionLabel: 'Add event',
          onPressed: onAdd,
        ),
        const SizedBox(height: 14),
        if (service.events.isEmpty)
          _EmptyCard(
            icon: Icons.add_circle_outline_rounded,
            title: 'Create your first stage event',
            subtitle: 'Add BlueMoon, Performance Day, Open Mic or Competition.',
            actionLabel: 'Add event',
            onAction: onAdd,
          )
        else
          ...service.events.map(
            (event) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _ManageEventTile(
                event: event,
                count: service.registeredCountFor(event.id),
                onToggle: () => unawaited(service.toggleEventActive(event.id)),
              ),
            ),
          ),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Artist registrations',
          subtitle: 'Shortlist performers and verify stage completion',
        ),
        const SizedBox(height: 12),
        if (service.registrations.isEmpty)
          const _EmptyCard(
            icon: Icons.people_outline_rounded,
            title: 'No artist registration',
            subtitle: 'Registered performers will appear here.',
          )
        else
          ...service.registrations.map((registration) {
            final event = service.eventById(registration.eventId);
            if (event == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ManageRegistrationTile(
                registration: registration,
                event: event,
                onShortlist: () => _setStatus(
                  registration,
                  StageRegistrationStatus.shortlisted,
                ),
                onPerformed: () =>
                    _setStatus(registration, StageRegistrationStatus.performed),
              ),
            );
          }),
      ],
    );
  }
}

class _ManageEventTile extends StatelessWidget {
  const _ManageEventTile({
    required this.event,
    required this.count,
    required this.onToggle,
  });

  final StageHubEvent event;
  final int count;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: event.active
                  ? AppColors.primaryRed.withValues(alpha: 0.14)
                  : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              _eventIcon(event.type),
              color: event.active
                  ? AppColors.brightRed
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: event.active
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${event.type.label} • $count/${event.maxSlots} slots',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: event.active,
            onChanged: (_) => onToggle(),
            activeTrackColor: AppColors.primaryRed,
          ),
        ],
      ),
    );
  }
}

class _ManageRegistrationTile extends StatelessWidget {
  const _ManageRegistrationTile({
    required this.registration,
    required this.event,
    required this.onShortlist,
    required this.onPerformed,
  });

  final StageRegistration registration;
  final StageHubEvent event;
  final VoidCallback onShortlist;
  final VoidCallback onPerformed;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryRed.withValues(alpha: 0.14),
                child: Text(
                  _initials(registration.artistName),
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      registration.artistName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${event.title} • ${registration.performanceTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: registration.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${registration.preparationPercent}% ready • ${registration.performanceType}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
              ),
              if (registration.status == StageRegistrationStatus.registered)
                FilledButton.tonal(
                  onPressed: onShortlist,
                  child: const Text('Shortlist', style: TextStyle(fontSize: 8)),
                )
              else if (registration.status ==
                  StageRegistrationStatus.shortlisted)
                FilledButton.icon(
                  onPressed: onPerformed,
                  icon: const Icon(Icons.verified_rounded, size: 15),
                  label: const Text(
                    'Mark performed',
                    style: TextStyle(fontSize: 8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final StageRegistrationStatus status;

  @override
  Widget build(BuildContext context) {
    final success = status == StageRegistrationStatus.performed;
    final cancelled = status == StageRegistrationStatus.cancelled;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: success
            ? const Color(0xFF183D29)
            : cancelled
            ? AppColors.surfaceLight
            : AppColors.primaryRed.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(
          color: success
              ? const Color(0xFF73E6A2)
              : cancelled
              ? AppColors.textSecondary
              : AppColors.brightRed,
          fontSize: 6,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _EventEditorSheet extends StatefulWidget {
  const _EventEditorSheet({required this.service});

  final StageHubService service;

  @override
  State<_EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends State<_EventEditorSheet> {
  final _title = TextEditingController();
  final _venue = TextEditingController(text: 'HS MUSIC • Prayagraj');
  final _description = TextEditingController();
  StageEventType _type = StageEventType.blueMoon;
  String _branch = 'All Branches';
  DateTime _date = DateTime.now().add(const Duration(days: 30));
  TimeOfDay _time = const TimeOfDay(hour: 17, minute: 0);
  int _slots = 30;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _venue.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (value != null && mounted) setState(() => _date = value);
  }

  Future<void> _pickTime() async {
    final value = await showTimePicker(context: context, initialTime: _time);
    if (value != null && mounted) setState(() => _time = value);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final date = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    final result = await widget.service.createEvent(
      title: _title.text,
      type: _type,
      date: date,
      venue: _venue.text,
      branch: _branch,
      description: _description.text,
      maxSlots: _slots,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Create stage event',
      children: [
        TextField(
          controller: _title,
          maxLength: 70,
          decoration: const InputDecoration(
            labelText: 'Event title',
            hintText: 'Example: BlueMoon Season 4',
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<StageEventType>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Event type'),
          items: StageEventType.values
              .map(
                (type) =>
                    DropdownMenuItem(value: type, child: Text(type.label)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _type = value);
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _branch,
          decoration: const InputDecoration(labelText: 'Branch'),
          items: stageBranchOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _branch = value);
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _venue,
          maxLength: 100,
          decoration: const InputDecoration(
            labelText: 'Venue',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _PickerTile(
                icon: Icons.calendar_today_rounded,
                label: _dateLabel(_date),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _PickerTile(
                icon: Icons.schedule_rounded,
                label: _time.format(context),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _StepperRow(
          label: 'Performance slots',
          value: '$_slots artists',
          onMinus: _slots > 5 ? () => setState(() => _slots -= 5) : null,
          onPlus: _slots < 500 ? () => setState(() => _slots += 5) : null,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _description,
          maxLength: 240,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Event description',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        _SaveButton(
          saving: _saving,
          label: 'Create event',
          icon: Icons.add_rounded,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _RegistrationSheet extends StatefulWidget {
  const _RegistrationSheet({
    required this.service,
    required this.event,
    required this.profile,
  });

  final StageHubService service;
  final StageHubEvent event;
  final StudentProfile? profile;

  @override
  State<_RegistrationSheet> createState() => _RegistrationSheetState();
}

class _RegistrationSheetState extends State<_RegistrationSheet> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  String _type = 'Solo';
  int _duration = 4;
  bool _trackRequired = true;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final profile = widget.profile;
    final result = await widget.service.registerArtist(
      eventId: widget.event.id,
      artistName: profile?.fullName ?? 'HS MUSIC Artist',
      course: profile?.course ?? 'Music',
      branch: profile?.branch ?? 'HS MUSIC',
      performanceTitle: _title.text,
      performanceType: _type,
      durationMinutes: _duration,
      trackRequired: _trackRequired,
      notes: _notes.text,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Stage registration',
      children: [
        Text(
          widget.event.title,
          style: const TextStyle(
            color: AppColors.brightRed,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _title,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Song / performance title',
            prefixIcon: Icon(Icons.music_note_rounded),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Performance type'),
          items: stagePerformanceTypes
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _type = value);
          },
        ),
        const SizedBox(height: 14),
        _StepperRow(
          label: 'Performance duration',
          value: '$_duration min',
          onMinus: _duration > 1 ? () => setState(() => _duration--) : null,
          onPlus: _duration < 30 ? () => setState(() => _duration++) : null,
        ),
        const SizedBox(height: 10),
        SwitchListTile.adaptive(
          value: _trackRequired,
          onChanged: (value) => setState(() => _trackRequired = value),
          contentPadding: EdgeInsets.zero,
          activeTrackColor: AppColors.primaryRed,
          title: const Text(
            'Backing track required',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 11),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notes,
          maxLength: 180,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Stage requirements / notes',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        _SaveButton(
          saving: _saving,
          label: 'Confirm registration',
          icon: Icons.how_to_reg_rounded,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _EditorShell extends StatelessWidget {
  const _EditorShell({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        padding: const EdgeInsets.fromLTRB(20, 13, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.brightRed, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    this.onMinus,
    this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_rounded),
          ),
          IconButton.filled(
            onPressed: onPlus,
            style: IconButton.styleFrom(backgroundColor: AppColors.primaryRed),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.saving,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final bool saving;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: saving ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      icon: saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(saving ? 'Saving…' : label),
    );
  }
}

class _TitleWithAction extends StatelessWidget {
  const _TitleWithAction({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _SectionTitle(title: title, subtitle: subtitle),
        ),
        const SizedBox(width: 10),
        FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: Text(actionLabel, style: const TextStyle(fontSize: 9)),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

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
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 13),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _StageBackground extends StatelessWidget {
  const _StageBackground();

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
      child: CustomPaint(painter: _StageGlowPainter()),
    );
  }
}

class _StageGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.primaryRed.withValues(alpha: 0.13),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.84, size.height * 0.07),
              radius: size.width * 0.72,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.07),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

IconData _eventIcon(StageEventType type) => switch (type) {
  StageEventType.blueMoon => Icons.nightlight_round,
  StageEventType.performanceDay => Icons.theater_comedy_rounded,
  StageEventType.openMic => Icons.mic_external_on_rounded,
  StageEventType.competition => Icons.emoji_events_rounded,
};

String _dateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _dateTimeLabel(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '${_dateLabel(date)} • $hour:$minute $period';
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'HS';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
