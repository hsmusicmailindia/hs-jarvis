import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/artist_score.dart';
import 'package:hs_music_ai/models/stage_hub.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/stage_hub_service.dart';

void main() {
  test('registers, prepares and verifies a BlueMoon performance', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 8, 1, 10);
    final artistScore = ArtistScoreService();
    await artistScore.load();
    final service = StageHubService(
      artistScoreService: artistScore,
      nowProvider: () => now,
    );
    await service.load();

    final created = await service.createEvent(
      title: 'BlueMoon 2026',
      type: StageEventType.blueMoon,
      date: DateTime(2026, 9, 5, 18, 30),
      venue: 'HS MUSIC Auditorium',
      branch: 'Preetam Nagar',
      description: 'Annual student showcase.',
      maxSlots: 40,
    );
    expect(created.success, isTrue);

    final event = service.events.single;
    final registered = await service.registerArtist(
      eventId: event.id,
      artistName: 'Riya Singh',
      course: 'Singing',
      branch: 'Preetam Nagar',
      performanceTitle: 'Aaj Jaane Ki Zid Na Karo',
      performanceType: 'Solo',
      durationMinutes: 5,
      trackRequired: true,
      notes: 'Need one microphone.',
    );
    expect(registered.success, isTrue);

    final duplicate = await service.registerArtist(
      eventId: event.id,
      artistName: 'Riya Singh',
      course: 'Singing',
      branch: 'Preetam Nagar',
      performanceTitle: 'Second song',
      performanceType: 'Solo',
      durationMinutes: 4,
      trackRequired: true,
      notes: '',
    );
    expect(duplicate.success, isFalse);

    final registration = service.registrations.single;
    for (final itemId in stagePreparationItems.keys.take(3)) {
      await service.togglePreparation(registration.id, itemId);
    }
    expect(service.registrations.single.preparationPercent, 60);

    final shortlisted = await service.updateRegistrationStatus(
      registrationId: registration.id,
      status: StageRegistrationStatus.shortlisted,
    );
    expect(shortlisted.success, isTrue);
    final performed = await service.updateRegistrationStatus(
      registrationId: registration.id,
      status: StageRegistrationStatus.performed,
    );
    expect(performed.success, isTrue);
    expect(
      service.registrations.single.status,
      StageRegistrationStatus.performed,
    );
    expect(service.registrations.single.scoreAwarded, isTrue);
    expect(service.performedCount, 1);

    final verified = artistScore.verifiedEvents.single;
    expect(verified.type, ArtistScoreActivityType.blueMoonPerformance);
    expect(verified.points, 80);
    expect(verified.verifiedBy, 'HS MUSIC Stage Team');
    expect(service.stageArtistPoints, 80);

    final reloaded = StageHubService(
      artistScoreService: artistScore,
      nowProvider: () => now,
    );
    await reloaded.load();
    expect(reloaded.events.single.title, 'BlueMoon 2026');
    expect(
      reloaded.registrations.single.status,
      StageRegistrationStatus.performed,
    );
    reloaded.dispose();
    service.dispose();
    artistScore.dispose();
  });

  test('repairs invalid saved values and orphan registrations', () async {
    SharedPreferences.setMockInitialValues({
      'hs_music_stage_hub_v1': '''
        {
          "events": [
            {
              "id": "event-1",
              "title": "Performance Day",
              "type": "unknown",
              "date": "2026-09-01T17:00:00.000",
              "venue": "HS MUSIC Hall",
              "branch": "Unknown Branch",
              "description": "",
              "max_slots": 900,
              "active": true,
              "created_at": "2026-08-01T10:00:00.000"
            }
          ],
          "registrations": [
            {
              "id": "orphan",
              "event_id": "missing-event",
              "artist_name": "Artist",
              "course": "Music",
              "branch": "Online",
              "performance_title": "Song",
              "performance_type": "Unknown",
              "duration_minutes": 99,
              "track_required": false,
              "notes": "",
              "registered_at": "2026-08-01T10:00:00.000",
              "status": "unknown",
              "completed_preparation": ["song_locked", "invalid"],
              "score_awarded": false
            }
          ]
        }
      ''',
    });
    final artistScore = ArtistScoreService();
    await artistScore.load();
    final service = StageHubService(artistScoreService: artistScore);
    await service.load();

    expect(service.events.single.type, StageEventType.performanceDay);
    expect(service.events.single.branch, 'All Branches');
    expect(service.events.single.maxSlots, 500);
    expect(service.registrations, isEmpty);
    service.dispose();
    artistScore.dispose();
  });
}
