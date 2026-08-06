import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/stage_hub.dart';
import 'artist_score_service.dart';

class StageHubService extends ChangeNotifier {
  StageHubService({
    required ArtistScoreService artistScoreService,
    DateTime Function()? nowProvider,
  }) : _artistScoreService = artistScoreService,
       _nowProvider = nowProvider ?? DateTime.now;

  static const _storageKey = 'hs_music_stage_hub_v1';

  final ArtistScoreService _artistScoreService;
  final DateTime Function() _nowProvider;
  final List<StageHubEvent> _events = [];
  final List<StageRegistration> _registrations = [];
  bool _loaded = false;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  List<StageHubEvent> get events => List.unmodifiable(_events);
  List<StageRegistration> get registrations =>
      List.unmodifiable(_registrations);
  List<StageHubEvent> get activeEvents =>
      _events.where((event) => event.active).toList(growable: false);
  int get activeEventCount => activeEvents.length;
  int get registrationCount => _registrations
      .where((item) => item.status != StageRegistrationStatus.cancelled)
      .length;
  int get readyCount => _registrations
      .where(
        (item) =>
            item.status != StageRegistrationStatus.cancelled &&
            item.preparationProgress >= 0.8,
      )
      .length;
  int get performedCount => _registrations
      .where((item) => item.status == StageRegistrationStatus.performed)
      .length;
  int get stageArtistPoints => _artistScoreService.stageAndCreativityScore;

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        _events
          ..clear()
          ..addAll(
            (map['events'] as List<dynamic>? ?? const []).whereType<Map>().map(
              (item) => StageHubEvent.fromMap(Map<String, dynamic>.from(item)),
            ),
          );
        _registrations
          ..clear()
          ..addAll(
            (map['registrations'] as List<dynamic>? ?? const [])
                .whereType<Map>()
                .map(
                  (item) => StageRegistration.fromMap(
                    Map<String, dynamic>.from(item),
                  ),
                ),
          );
        _repairReferences();
      } catch (_) {
        _events.clear();
        _registrations.clear();
      }
    }
    _sort();
    _loaded = true;
    notifyListeners();
  }

  Future<StageHubActionResult> createEvent({
    required String title,
    required StageEventType type,
    required DateTime date,
    required String venue,
    required String branch,
    required String description,
    required int maxSlots,
  }) async {
    final cleanTitle = title.trim();
    final cleanVenue = venue.trim();
    final cleanDescription = description.trim();
    if (cleanTitle.length < 3) {
      return const StageHubActionResult(
        success: false,
        message: 'Enter an event title.',
      );
    }
    if (cleanVenue.length < 3) {
      return const StageHubActionResult(
        success: false,
        message: 'Enter the event venue.',
      );
    }
    if (cleanDescription.length > 240) {
      return const StageHubActionResult(
        success: false,
        message: 'Event description must stay within 240 characters.',
      );
    }
    final now = _nowProvider();
    _events.add(
      StageHubEvent(
        id: 'event_${now.microsecondsSinceEpoch}',
        title: cleanTitle,
        type: type,
        date: DateTime(date.year, date.month, date.day, date.hour, date.minute),
        venue: cleanVenue,
        branch: stageBranchOptions.contains(branch) ? branch : 'All Branches',
        description: cleanDescription,
        maxSlots: maxSlots.clamp(1, 500).toInt(),
        active: true,
        createdAt: now,
      ),
    );
    await _commit();
    return const StageHubActionResult(
      success: true,
      message: 'Stage event created.',
    );
  }

  Future<void> toggleEventActive(String eventId) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index < 0) return;
    _events[index] = _events[index].copyWith(active: !_events[index].active);
    await _commit();
  }

  Future<StageHubActionResult> registerArtist({
    required String eventId,
    required String artistName,
    required String course,
    required String branch,
    required String performanceTitle,
    required String performanceType,
    required int durationMinutes,
    required bool trackRequired,
    required String notes,
  }) async {
    final event = eventById(eventId);
    if (event == null || !event.active) {
      return const StageHubActionResult(
        success: false,
        message: 'This event is not open for registration.',
      );
    }
    if (registrationForEvent(eventId) != null) {
      return const StageHubActionResult(
        success: false,
        message: 'You are already registered for this event.',
      );
    }
    final title = performanceTitle.trim();
    if (title.length < 2) {
      return const StageHubActionResult(
        success: false,
        message: 'Enter your song or performance title.',
      );
    }
    if (notes.trim().length > 180) {
      return const StageHubActionResult(
        success: false,
        message: 'Performance note must stay within 180 characters.',
      );
    }
    if (registeredCountFor(eventId) >= event.maxSlots) {
      return const StageHubActionResult(
        success: false,
        message: 'All performance slots for this event are filled.',
      );
    }
    final now = _nowProvider();
    _registrations.add(
      StageRegistration(
        id: 'registration_${now.microsecondsSinceEpoch}',
        eventId: eventId,
        artistName: artistName.trim().length >= 2
            ? artistName.trim()
            : 'HS MUSIC Artist',
        course: course.trim().isEmpty ? 'Music' : course.trim(),
        branch: branch.trim().isEmpty ? 'HS MUSIC' : branch.trim(),
        performanceTitle: title,
        performanceType: stagePerformanceTypes.contains(performanceType)
            ? performanceType
            : 'Solo',
        durationMinutes: durationMinutes.clamp(1, 30).toInt(),
        trackRequired: trackRequired,
        notes: notes.trim(),
        registeredAt: now,
        status: StageRegistrationStatus.registered,
        completedPreparation: const <String>{},
        scoreAwarded: false,
      ),
    );
    await _commit();
    return const StageHubActionResult(
      success: true,
      message: 'Stage registration completed.',
    );
  }

  Future<void> togglePreparation(String registrationId, String itemId) async {
    if (!stagePreparationItems.containsKey(itemId)) return;
    final index = _registrations.indexWhere(
      (item) => item.id == registrationId,
    );
    if (index < 0 ||
        _registrations[index].status == StageRegistrationStatus.cancelled) {
      return;
    }
    final completed = Set<String>.from(
      _registrations[index].completedPreparation,
    );
    if (!completed.add(itemId)) completed.remove(itemId);
    _registrations[index] = _registrations[index].copyWith(
      completedPreparation: completed,
    );
    await _commit();
  }

  Future<StageHubActionResult> updateRegistrationStatus({
    required String registrationId,
    required StageRegistrationStatus status,
  }) async {
    final index = _registrations.indexWhere(
      (item) => item.id == registrationId,
    );
    if (index < 0) {
      return const StageHubActionResult(
        success: false,
        message: 'Stage registration could not be found.',
      );
    }
    final current = _registrations[index];
    if (current.status == StageRegistrationStatus.performed) {
      return const StageHubActionResult(
        success: false,
        message: 'A verified performance cannot be changed.',
      );
    }
    if (status == StageRegistrationStatus.performed &&
        current.preparationProgress < 0.6) {
      return const StageHubActionResult(
        success: false,
        message: 'Complete at least 60% stage preparation first.',
      );
    }
    var scoreAwarded = current.scoreAwarded;
    if (status == StageRegistrationStatus.performed && !scoreAwarded) {
      final event = eventById(current.eventId);
      if (event == null) {
        return const StageHubActionResult(
          success: false,
          message: 'The linked event is unavailable.',
        );
      }
      await _artistScoreService.recordVerifiedActivity(
        type: event.type == StageEventType.blueMoon
            ? ArtistScoreActivityType.blueMoonPerformance
            : ArtistScoreActivityType.stagePerformance,
        title: '${event.title} • ${current.performanceTitle}',
        points: event.type.artistPoints,
        verifiedBy: 'HS MUSIC Stage Team',
        note: '${current.performanceType} • ${current.course}',
        verifiedAt: _nowProvider(),
      );
      scoreAwarded = true;
    }
    _registrations[index] = current.copyWith(
      status: status,
      scoreAwarded: scoreAwarded,
    );
    await _commit();
    return StageHubActionResult(
      success: true,
      message: status == StageRegistrationStatus.performed
          ? 'Performance verified and Artist Score updated.'
          : 'Registration marked ${status.label}.',
    );
  }

  StageHubEvent? eventById(String eventId) {
    for (final event in _events) {
      if (event.id == eventId) return event;
    }
    return null;
  }

  StageRegistration? registrationForEvent(String eventId) {
    for (final item in _registrations) {
      if (item.eventId == eventId &&
          item.status != StageRegistrationStatus.cancelled) {
        return item;
      }
    }
    return null;
  }

  int registeredCountFor(String eventId) => _registrations
      .where(
        (item) =>
            item.eventId == eventId &&
            item.status != StageRegistrationStatus.cancelled,
      )
      .length;

  Map<String, dynamic> exportForSync() => {
    'events': _events.map((event) => event.toMap()).toList(),
    'registrations': _registrations.map((item) => item.toMap()).toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _events
      ..clear()
      ..addAll(
        (map['events'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => StageHubEvent.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _registrations
      ..clear()
      ..addAll(
        (map['registrations'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) =>
                  StageRegistration.fromMap(Map<String, dynamic>.from(item)),
            ),
      );
    _repairReferences();
    _loaded = true;
    await _commit();
  }

  Future<void> _commit() async {
    _sort();
    _dataRevision++;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
    notifyListeners();
  }

  void _repairReferences() {
    final eventIds = _events.map((event) => event.id).toSet();
    _registrations.removeWhere((item) => !eventIds.contains(item.eventId));
  }

  void _sort() {
    _events.sort((a, b) {
      if (a.active != b.active) return a.active ? -1 : 1;
      return a.date.compareTo(b.date);
    });
    _registrations.sort((a, b) {
      if (a.status != b.status) {
        if (a.status == StageRegistrationStatus.performed) return 1;
        if (b.status == StageRegistrationStatus.performed) return -1;
      }
      return b.registeredAt.compareTo(a.registeredAt);
    });
  }
}
