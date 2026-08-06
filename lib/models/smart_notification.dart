enum SmartNotificationType { practice, streak, insight, achievement, system }

enum SmartNotificationDestination { learningPlan, voiceCoach, progress, none }

class ReminderSettings {
  const ReminderSettings({
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.soundEnabled,
    required this.smartNudges,
    required this.streakProtection,
    required this.updatedAt,
  });

  final bool enabled;
  final int hour;
  final int minute;
  final bool soundEnabled;
  final bool smartNudges;
  final bool streakProtection;
  final DateTime updatedAt;

  String get timeLabel {
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final displayMinute = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$displayHour:$displayMinute $period';
  }

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    bool? soundEnabled,
    bool? smartNudges,
    bool? streakProtection,
    DateTime? updatedAt,
  }) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      smartNudges: smartNudges ?? this.smartNudges,
      streakProtection: streakProtection ?? this.streakProtection,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'sound_enabled': soundEnabled,
    'smart_nudges': smartNudges,
    'streak_protection': streakProtection,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory ReminderSettings.fromMap(Map<String, dynamic> map) {
    return ReminderSettings(
      enabled: map['enabled'] as bool? ?? false,
      hour: ((map['hour'] as num?)?.toInt() ?? 18).clamp(0, 23).toInt(),
      minute: ((map['minute'] as num?)?.toInt() ?? 30).clamp(0, 59).toInt(),
      soundEnabled: map['sound_enabled'] as bool? ?? true,
      smartNudges: map['smart_nudges'] as bool? ?? true,
      streakProtection: map['streak_protection'] as bool? ?? true,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SmartNotificationItem {
  const SmartNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.destination,
    required this.createdAt,
    required this.isRead,
    this.isUrgent = false,
  });

  final String id;
  final String title;
  final String message;
  final SmartNotificationType type;
  final SmartNotificationDestination destination;
  final DateTime createdAt;
  final bool isRead;
  final bool isUrgent;

  SmartNotificationItem copyWith({bool? isRead}) {
    return SmartNotificationItem(
      id: id,
      title: title,
      message: message,
      type: type,
      destination: destination,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      isUrgent: isUrgent,
    );
  }
}

class ReminderActionResult {
  const ReminderActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
