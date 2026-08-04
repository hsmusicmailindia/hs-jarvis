import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/artist_hub.dart';
import 'package:hs_music_ai/services/ai_music_studio_service.dart';
import 'package:hs_music_ai/services/artist_hub_service.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/session_history_service.dart';
import 'package:hs_music_ai/services/student_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Artist Hub', () {
    test('repairs unsupported profile values and limits featured items', () {
      final profile = ArtistHubProfile.fromMap({
        'stage_name': '  HS Star  ',
        'bio': 'Artist bio',
        'genre': 'unsupported',
        'career_goal': 'unsupported',
        'featured_project_ids': ['one', 'two', 'three', 'four'],
      });
      expect(profile.stageName, 'HS Star');
      expect(profile.genre, ArtistGenre.bollywood);
      expect(profile.careerGoal, ArtistCareerGoal.stagePerformer);
      expect(profile.featuredProjectIds, ['one', 'two', 'three']);
    });

    test('saves and restores artist identity settings', () async {
      SharedPreferences.setMockInitialValues({});
      final history = SessionHistoryService.instance;
      await history.load();
      await history.clear();
      final score = ArtistScoreService();
      await score.load();
      final studio = AiMusicStudioService(previewRenderer: (_) async => null);
      await studio.load();
      final auth = StudentAuthService();
      await auth.load();
      final service = ArtistHubService(
        authService: auth,
        sessionHistoryService: history,
        artistScoreService: score,
        musicStudioService: studio,
      );
      await service.load();
      final result = await service.updateProfile(
        stageName: 'Riya Voice',
        bio: 'Bollywood vocalist building a confident stage portfolio.',
        genre: ArtistGenre.bollywood,
        careerGoal: ArtistCareerGoal.playbackArtist,
        openToCollaboration: true,
      );
      expect(result.success, isTrue);

      final restored = ArtistHubService(
        authService: auth,
        sessionHistoryService: history,
        artistScoreService: score,
        musicStudioService: studio,
      );
      await restored.load();
      expect(restored.profile.stageName, 'Riya Voice');
      expect(restored.profile.careerGoal, ArtistCareerGoal.playbackArtist);
      expect(restored.profile.openToCollaboration, isTrue);
      expect(restored.profileCompleteness, greaterThan(50));
      restored.dispose();
      service.dispose();
      studio.dispose();
      score.dispose();
      auth.dispose();
    });
  });
}
