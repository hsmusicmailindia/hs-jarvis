import '../models/coach_session_result.dart';

class SessionReportService {
  SessionReportService._();

  static final SessionReportService instance =
      SessionReportService._();

  final List<CoachSessionResult> _sessions = [];

  List<CoachSessionResult> get sessions =>
      List.unmodifiable(_sessions);

  void addSession(CoachSessionResult session) {
    _sessions.insert(0, session);
  }

  void clear() {
    _sessions.clear();
  }

  int get totalSessions => _sessions.length;

  int get totalPracticeMinutes =>
      _sessions.fold(
        0,
        (sum, session) => sum + session.practiceMinutes,
      );

  int get totalXp =>
      _sessions.fold(
        0,
        (sum, session) => sum + session.xpEarned,
      );

  double get averageCoachScore {
    if (_sessions.isEmpty) return 0;

    final total = _sessions.fold<double>(
      0,
      (sum, session) => sum + session.coachScore,
    );

    return total / _sessions.length;
  }

  double get averageAccuracy {
    if (_sessions.isEmpty) return 0;

    final total = _sessions.fold<double>(
      0,
      (sum, session) => sum + session.averageAccuracy,
    );

    return total / _sessions.length;
  }

  double get averageStability {
    if (_sessions.isEmpty) return 0;

    final total = _sessions.fold<double>(
      0,
      (sum, session) => sum + session.averageStability,
    );

    return total / _sessions.length;
  }

  CoachSessionResult? get bestSession {
    if (_sessions.isEmpty) return null;

    CoachSessionResult best = _sessions.first;

    for (final session in _sessions) {
      if (session.coachScore > best.coachScore) {
        best = session;
      }
    }

    return best;
  }

  CoachSessionResult? get latestSession {
    if (_sessions.isEmpty) return null;

    return _sessions.first;
  }

  Map<String, dynamic> exportSummary() {
    return {
      'totalSessions': totalSessions,
      'totalPracticeMinutes': totalPracticeMinutes,
      'totalXp': totalXp,
      'averageCoachScore': averageCoachScore,
      'averageAccuracy': averageAccuracy,
      'averageStability': averageStability,
    };
  }
}