enum StageEventType { blueMoon, performanceDay, openMic, competition }

extension StageEventTypeData on StageEventType {
  String get label => switch (this) {
    StageEventType.blueMoon => 'BlueMoon',
    StageEventType.performanceDay => 'Performance Day',
    StageEventType.openMic => 'Open Mic',
    StageEventType.competition => 'Competition',
  };

  int get artistPoints => switch (this) {
    StageEventType.blueMoon => 80,
    StageEventType.performanceDay => 40,
    StageEventType.openMic => 40,
    StageEventType.competition => 40,
  };
}

enum StageRegistrationStatus { registered, shortlisted, performed, cancelled }

extension StageRegistrationStatusData on StageRegistrationStatus {
  String get label => switch (this) {
    StageRegistrationStatus.registered => 'Registered',
    StageRegistrationStatus.shortlisted => 'Shortlisted',
    StageRegistrationStatus.performed => 'Performed',
    StageRegistrationStatus.cancelled => 'Cancelled',
  };
}

const stagePerformanceTypes = ['Solo', 'Duet', 'Group', 'Instrumental'];

const stagePreparationItems = <String, String>{
  'song_locked': 'Song / performance locked',
  'lyrics_ready': 'Lyrics or notes ready',
  'track_ready': 'Backing track ready',
  'rehearsal_done': 'Full rehearsal completed',
  'stage_briefing': 'Stage briefing completed',
};

const stageBranchOptions = [
  'All Branches',
  'Preetam Nagar',
  'Kalindipuram',
  'Online',
];

class StageHubEvent {
  const StageHubEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.date,
    required this.venue,
    required this.branch,
    required this.description,
    required this.maxSlots,
    required this.active,
    required this.createdAt,
  });

  final String id;
  final String title;
  final StageEventType type;
  final DateTime date;
  final String venue;
  final String branch;
  final String description;
  final int maxSlots;
  final bool active;
  final DateTime createdAt;

  StageHubEvent copyWith({bool? active}) {
    return StageHubEvent(
      id: id,
      title: title,
      type: type,
      date: date,
      venue: venue,
      branch: branch,
      description: description,
      maxSlots: maxSlots,
      active: active ?? this.active,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'type': type.name,
    'date': date.toIso8601String(),
    'venue': venue,
    'branch': branch,
    'description': description,
    'max_slots': maxSlots,
    'active': active,
    'created_at': createdAt.toIso8601String(),
  };

  factory StageHubEvent.fromMap(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? '';
    final branch = map['branch'] as String? ?? 'All Branches';
    return StageHubEvent(
      id: map['id'] as String? ?? 'event',
      title: (map['title'] as String? ?? 'HS MUSIC Stage Event').trim(),
      type: StageEventType.values.firstWhere(
        (item) => item.name == typeName,
        orElse: () => StageEventType.performanceDay,
      ),
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      venue: (map['venue'] as String? ?? 'HS MUSIC • Prayagraj').trim(),
      branch: stageBranchOptions.contains(branch) ? branch : 'All Branches',
      description: (map['description'] as String? ?? '').trim(),
      maxSlots: ((map['max_slots'] as num?)?.toInt() ?? 30)
          .clamp(1, 500)
          .toInt(),
      active: map['active'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class StageRegistration {
  const StageRegistration({
    required this.id,
    required this.eventId,
    required this.artistName,
    required this.course,
    required this.branch,
    required this.performanceTitle,
    required this.performanceType,
    required this.durationMinutes,
    required this.trackRequired,
    required this.notes,
    required this.registeredAt,
    required this.status,
    required this.completedPreparation,
    required this.scoreAwarded,
  });

  final String id;
  final String eventId;
  final String artistName;
  final String course;
  final String branch;
  final String performanceTitle;
  final String performanceType;
  final int durationMinutes;
  final bool trackRequired;
  final String notes;
  final DateTime registeredAt;
  final StageRegistrationStatus status;
  final Set<String> completedPreparation;
  final bool scoreAwarded;

  double get preparationProgress =>
      (completedPreparation.length / stagePreparationItems.length)
          .clamp(0.0, 1.0)
          .toDouble();

  int get preparationPercent => (preparationProgress * 100).round();

  StageRegistration copyWith({
    StageRegistrationStatus? status,
    Set<String>? completedPreparation,
    bool? scoreAwarded,
  }) {
    return StageRegistration(
      id: id,
      eventId: eventId,
      artistName: artistName,
      course: course,
      branch: branch,
      performanceTitle: performanceTitle,
      performanceType: performanceType,
      durationMinutes: durationMinutes,
      trackRequired: trackRequired,
      notes: notes,
      registeredAt: registeredAt,
      status: status ?? this.status,
      completedPreparation:
          completedPreparation ?? Set<String>.from(this.completedPreparation),
      scoreAwarded: scoreAwarded ?? this.scoreAwarded,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'event_id': eventId,
    'artist_name': artistName,
    'course': course,
    'branch': branch,
    'performance_title': performanceTitle,
    'performance_type': performanceType,
    'duration_minutes': durationMinutes,
    'track_required': trackRequired,
    'notes': notes,
    'registered_at': registeredAt.toIso8601String(),
    'status': status.name,
    'completed_preparation': completedPreparation.toList(),
    'score_awarded': scoreAwarded,
  };

  factory StageRegistration.fromMap(Map<String, dynamic> map) {
    final rawStatus = map['status'] as String? ?? '';
    final performanceType = map['performance_type'] as String? ?? 'Solo';
    return StageRegistration(
      id: map['id'] as String? ?? 'registration',
      eventId: map['event_id'] as String? ?? '',
      artistName: (map['artist_name'] as String? ?? 'HS MUSIC Artist').trim(),
      course: (map['course'] as String? ?? 'Music').trim(),
      branch: (map['branch'] as String? ?? 'HS MUSIC').trim(),
      performanceTitle:
          (map['performance_title'] as String? ?? 'Stage Performance').trim(),
      performanceType: stagePerformanceTypes.contains(performanceType)
          ? performanceType
          : 'Solo',
      durationMinutes: ((map['duration_minutes'] as num?)?.toInt() ?? 4)
          .clamp(1, 30)
          .toInt(),
      trackRequired: map['track_required'] as bool? ?? true,
      notes: (map['notes'] as String? ?? '').trim(),
      registeredAt:
          DateTime.tryParse(map['registered_at'] as String? ?? '') ??
          DateTime.now(),
      status: StageRegistrationStatus.values.firstWhere(
        (item) => item.name == rawStatus,
        orElse: () => StageRegistrationStatus.registered,
      ),
      completedPreparation:
          (map['completed_preparation'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .where(stagePreparationItems.containsKey)
              .toSet(),
      scoreAwarded: map['score_awarded'] as bool? ?? false,
    );
  }
}

class StageHubActionResult {
  const StageHubActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
