import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/session_record.dart';

enum SessionHistorySort { newest, oldest, highestScore, longest }

class SessionHistoryService extends ChangeNotifier {
  SessionHistoryService._();

  static final SessionHistoryService instance = SessionHistoryService._();
  static const _storageKey = 'hs_music_session_history_v1';

  final List<SessionRecord> _sessions = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<SessionRecord> get sessions => List.unmodifiable(_sessions);
  int get totalSessions => _sessions.length;
  int get totalPracticeSeconds =>
      _sessions.fold(0, (sum, item) => sum + item.practiceSeconds);
  double get averageCoachScore => _sessions.isEmpty
      ? 0
      : _sessions.fold<int>(0, (sum, item) => sum + item.coachScore) /
            _sessions.length;

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _sessions
          ..clear()
          ..addAll(
            decoded.map(
              (item) =>
                  SessionRecord.fromMap(Map<String, dynamic>.from(item as Map)),
            ),
          );
      } catch (_) {
        _sessions.clear();
      }
    }
    _sortNewestFirst();
    _loaded = true;
    notifyListeners();
  }

  Future<void> add(SessionRecord record) async {
    await load();
    _sessions.removeWhere((item) => item.id == record.id);
    _sessions.insert(0, record);
    await _persist();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await load();
    _sessions.removeWhere((item) => item.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    await load();
    final index = _sessions.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _sessions[index] = _sessions[index].copyWith(
      isFavorite: !_sessions[index].isFavorite,
    );
    await _persist();
    notifyListeners();
  }

  List<SessionRecord> query({
    String search = '',
    bool favoritesOnly = false,
    SessionHistorySort sort = SessionHistorySort.newest,
  }) {
    final normalized = search.trim().toLowerCase();
    final result = _sessions.where((item) {
      if (favoritesOnly && !item.isFavorite) return false;
      if (normalized.isEmpty) return true;
      final haystack = [
        item.title,
        item.moduleName,
        item.detectedScale ?? '',
        item.voiceType ?? '',
        item.lowestNote ?? '',
        item.highestNote ?? '',
      ].join(' ').toLowerCase();
      return haystack.contains(normalized);
    }).toList();

    switch (sort) {
      case SessionHistorySort.newest:
        result.sort((a, b) => b.completedAt.compareTo(a.completedAt));
        break;
      case SessionHistorySort.oldest:
        result.sort((a, b) => a.completedAt.compareTo(b.completedAt));
        break;
      case SessionHistorySort.highestScore:
        result.sort((a, b) => b.coachScore.compareTo(a.coachScore));
        break;
      case SessionHistorySort.longest:
        result.sort((a, b) => b.practiceSeconds.compareTo(a.practiceSeconds));
        break;
    }
    return result;
  }

  Future<void> clear() async {
    _sessions.clear();
    await _persist();
    notifyListeners();
  }

  Future<void> replaceFromSync(List<SessionRecord> records) async {
    _sessions
      ..clear()
      ..addAll(records);
    _sortNewestFirst();
    _loaded = true;
    await _persist();
    notifyListeners();
  }

  void _sortNewestFirst() =>
      _sessions.sort((a, b) => b.completedAt.compareTo(a.completedAt));

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_sessions.map((item) => item.toMap()).toList()),
    );
  }
}
