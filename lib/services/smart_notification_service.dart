import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/smart_notification.dart';
import '../models/voice_coach.dart';
import 'learning_plan_service.dart';
import 'reminder_scheduler.dart';
import 'voice_coach_service.dart';

class SmartNotificationService extends ChangeNotifier {
  SmartNotificationService({
    required LearningPlanService learningPlanService,
    required VoiceCoachService voiceCoachService,
    ReminderScheduler? scheduler,
    DateTime Function()? nowProvider,
    ValueChanged<String?>? onNotificationTap,
  }) : _learningPlanService = learningPlanService,
       _voiceCoachService = voiceCoachService,
       _scheduler = scheduler ?? LocalReminderScheduler(),
       _nowProvider = nowProvider ?? DateTime.now,
       _onNotificationTap = onNotificationTap,
       _settings = ReminderSettings(
         enabled: false,
         hour: 18,
         minute: 30,
         soundEnabled: true,
         smartNudges: true,
         streakProtection: true,
         updatedAt: (nowProvider ?? DateTime.now)(),
       );

  static const _storageKey = 'hs_music_smart_notifications_v1';

  final LearningPlanService _learningPlanService;
  final VoiceCoachService _voiceCoachService;
  final ReminderScheduler _scheduler;
  final DateTime Function() _nowProvider;
  final ValueChanged<String?>? _onNotificationTap;
  final Set<String> _readIds = {};

  ReminderSettings _settings;
  List<SmartNotificationItem> _items = const [];
  int _pendingCount = 0;
  bool _loaded = false;

  ReminderSettings get settings => _settings;
  List<SmartNotificationItem> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((item) => !item.isRead).length;
  int get pendingCount => _pendingCount;
  bool get isLoaded => _loaded;

  String get scheduleDaysLabel {
    const shortDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final days = _learningPlanService.settings.preferredWeekdays;
    if (days.length == 7) return 'Every day';
    return days.map((day) => shortDays[day - 1]).join(', ');
  }

  Future<void> load() async {
    if (_loaded) return;
    await _scheduler.initialize((payload) {
      _onNotificationTap?.call(payload);
    });
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        _readIds.clear();
      }
    }
    if (_settings.enabled) {
      await _scheduleSafely();
    }
    _pendingCount = await _scheduler.pendingCount();
    _rebuildInbox();
    _loaded = true;
    notifyListeners();
  }

  Future<void> refresh({bool reschedule = false}) async {
    if (!_loaded) return;
    if (reschedule && _settings.enabled) await _scheduleSafely();
    _rebuildInbox();
    notifyListeners();
  }

  Future<ReminderActionResult> updateSettings({
    bool? enabled,
    int? hour,
    int? minute,
    bool? soundEnabled,
    bool? smartNudges,
    bool? streakProtection,
  }) async {
    final wantsEnabled = enabled ?? _settings.enabled;
    if (wantsEnabled && !_settings.enabled) {
      final granted = await _scheduler.requestPermission();
      if (!granted) {
        return const ReminderActionResult(
          success: false,
          message:
              'Notification permission was not granted. You can enable it in phone settings.',
        );
      }
    }

    _settings = _settings.copyWith(
      enabled: wantsEnabled,
      hour: hour?.clamp(0, 23).toInt(),
      minute: minute?.clamp(0, 59).toInt(),
      soundEnabled: soundEnabled,
      smartNudges: smartNudges,
      streakProtection: streakProtection,
      updatedAt: _nowProvider(),
    );
    if (_settings.enabled) {
      await _scheduleSafely();
    } else {
      await _scheduler.cancelPracticeReminders();
      _pendingCount = 0;
    }
    _rebuildInbox();
    await _save();
    notifyListeners();
    return ReminderActionResult(
      success: true,
      message: _settings.enabled
          ? 'Practice reminders set for ${_settings.timeLabel}.'
          : 'Practice reminders turned off.',
    );
  }

  Future<ReminderActionResult> sendTestReminder() async {
    if (!_settings.enabled) {
      return const ReminderActionResult(
        success: false,
        message: 'Turn on practice reminders first.',
      );
    }
    try {
      await _scheduler.showTest(
        title: 'Your music practice is ready',
        body:
            '${_learningPlanService.settings.dailyMinutes} minutes today can move your music forward.',
        sound: _settings.soundEnabled,
      );
      return const ReminderActionResult(
        success: true,
        message: 'Test reminder sent. Check your notification panel.',
      );
    } catch (_) {
      return const ReminderActionResult(
        success: false,
        message:
            'Test reminder could not be sent. Check phone notification settings.',
      );
    }
  }

  Future<void> markRead(String id) async {
    if (!_readIds.add(id)) return;
    _items = _items
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
    await _save();
    notifyListeners();
  }

  Future<void> markAllRead() async {
    _readIds.addAll(_items.map((item) => item.id));
    _items = _items.map((item) => item.copyWith(isRead: true)).toList();
    await _save();
    notifyListeners();
  }

  Map<String, dynamic> exportForSync() => {
    'settings': _settings.toMap(),
    'read_ids': _readIds.toList()..sort(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _applyMap(map);
    if (_settings.enabled) {
      await _scheduleSafely();
    } else {
      await _scheduler.cancelPracticeReminders();
      _pendingCount = 0;
    }
    _rebuildInbox();
    await _save();
    notifyListeners();
  }

  Future<void> _scheduleSafely() async {
    try {
      await _scheduler.scheduleWeekly(
        weekdays: _learningPlanService.settings.preferredWeekdays,
        hour: _settings.hour,
        minute: _settings.minute,
        title: 'Time for your HS MUSIC practice',
        body:
            '${_learningPlanService.settings.dailyMinutes} min personal plan • ${_voiceCoachService.primaryFocus.title}',
        sound: _settings.soundEnabled,
      );
      _pendingCount = await _scheduler.pendingCount();
    } catch (_) {
      _pendingCount = 0;
    }
  }

  void _rebuildInbox() {
    final now = _nowProvider();
    final dateId = _dateKey(now);
    final plannedToday = _learningPlanService.settings.preferredWeekdays
        .contains(now.weekday);
    final result = <SmartNotificationItem>[];

    if (!_settings.enabled) {
      result.add(
        _item(
          id: 'reminder_setup',
          title: 'Never miss your riyaaz',
          message:
              'Turn on a smart reminder for the days in your personal learning plan.',
          type: SmartNotificationType.system,
          destination: SmartNotificationDestination.none,
          createdAt: now,
          urgent: true,
        ),
      );
    }

    if (_voiceCoachService.todayCompleted) {
      result.add(
        _item(
          id: 'practice_complete_$dateId',
          title: 'Today’s practice complete',
          message:
              'Beautiful work. Your consistency is building a stronger artist every day.',
          type: SmartNotificationType.achievement,
          destination: SmartNotificationDestination.progress,
          createdAt: now,
        ),
      );
    } else if (plannedToday) {
      result.add(
        _item(
          id: 'practice_plan_$dateId',
          title: 'Today’s personal plan is ready',
          message:
              '${_learningPlanService.settings.dailyMinutes} min • ${_voiceCoachService.primaryFocus.title} • AI review',
          type: SmartNotificationType.practice,
          destination: SmartNotificationDestination.learningPlan,
          createdAt: now,
          urgent: true,
        ),
      );
    }

    if (_settings.streakProtection &&
        _voiceCoachService.currentStreak >= 2 &&
        !_voiceCoachService.todayCompleted) {
      result.add(
        _item(
          id: 'streak_$dateId',
          title: 'Protect your ${_voiceCoachService.currentStreak}-day streak',
          message:
              'A short focused session today will keep your momentum alive.',
          type: SmartNotificationType.streak,
          destination: SmartNotificationDestination.voiceCoach,
          createdAt: now.subtract(const Duration(minutes: 12)),
          urgent: true,
        ),
      );
    }

    if (_settings.smartNudges) {
      result.add(
        _item(
          id: 'coach_focus_$dateId',
          title: 'AI Coach focus: ${_voiceCoachService.primaryFocus.title}',
          message: _voiceCoachService.completedSessions == 0
              ? 'Complete your first Vocal AI check to unlock deeper personal insights.'
              : _voiceCoachService.coachMessage,
          type: SmartNotificationType.insight,
          destination: SmartNotificationDestination.voiceCoach,
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
      );
      result.add(
        _item(
          id: 'weekly_${_weekKey(now)}',
          title:
              '${_learningPlanService.weeklyCompletedDays}/${_learningPlanService.weeklyPlannedDays} planned days complete',
          message:
              'Open your dashboard to review this week and choose the next best action.',
          type: SmartNotificationType.insight,
          destination: SmartNotificationDestination.progress,
          createdAt: now.subtract(const Duration(hours: 3)),
        ),
      );
    }

    _items = result;
  }

  SmartNotificationItem _item({
    required String id,
    required String title,
    required String message,
    required SmartNotificationType type,
    required SmartNotificationDestination destination,
    required DateTime createdAt,
    bool urgent = false,
  }) {
    return SmartNotificationItem(
      id: id,
      title: title,
      message: message,
      type: type,
      destination: destination,
      createdAt: createdAt,
      isRead: _readIds.contains(id),
      isUrgent: urgent,
    );
  }

  void _applyMap(Map<String, dynamic> map) {
    final settingsMap = map['settings'];
    if (settingsMap is Map) {
      _settings = ReminderSettings.fromMap(
        Map<String, dynamic>.from(settingsMap),
      );
    }
    _readIds
      ..clear()
      ..addAll(
        (map['read_ids'] as List<dynamic>? ?? const []).whereType<String>(),
      );
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
  }

  String _dateKey(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _weekKey(DateTime value) {
    final monday = value.subtract(Duration(days: value.weekday - 1));
    return _dateKey(monday);
  }
}
