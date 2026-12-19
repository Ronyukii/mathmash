import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/challenge_models.dart';
import 'storage_scope.dart';
import 'sync/sync_coordinator.dart';

class ChallengeSessionStore extends ChangeNotifier {
  ChallengeSessionStore({bool autoLoad = false}) {
    if (autoLoad) {
      unawaited(load());
    }
  }

  static final ChallengeSessionStore instance =
      ChallengeSessionStore(autoLoad: true);

  static const String storageKey = 'mathmash_challenge_sessions_v1';

  String get _activeStorageKey => StorageScope.key(storageKey);

  final List<ChallengeResult> _history = <ChallengeResult>[];
  final Map<ChallengeMode, ChallengeModeStats> _byMode =
      <ChallengeMode, ChallengeModeStats>{};
  final Map<String, ChallengeModeStats> _byModeAndForm =
      <String, ChallengeModeStats>{};
  final Map<String, ChallengeModeStats> _byFormAndTopic =
      <String, ChallengeModeStats>{};

  int _totalSessionsCompleted = 0;
  int _bestOverallStreak = 0;
  int _mutationEpoch = 0;
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  int get totalSessionsCompleted => _totalSessionsCompleted;
  int get bestOverallStreak => _bestOverallStreak;
  List<ChallengeResult> get history =>
      List<ChallengeResult>.unmodifiable(_history);

  ChallengeModeStats statsForMode(ChallengeMode mode, {SchoolForm? form}) {
    if (form != null) {
      return statsForModeAndForm(mode, form);
    }
    return _byMode[mode] ?? ChallengeModeStats.empty;
  }

  ChallengeModeStats statsForModeAndForm(ChallengeMode mode, SchoolForm form) {
    return _byModeAndForm[_modeFormKey(mode, form)] ??
        ChallengeModeStats.empty;
  }

  ChallengeModeStats statsForTopic(SchoolForm form, ChallengeTopic topic) {
    return _byFormAndTopic[_formTopicKey(form, topic)] ??
        ChallengeModeStats.empty;
  }

  String _modeFormKey(ChallengeMode mode, SchoolForm form) =>
      '${mode.name}::${form.name}';

  String _formTopicKey(SchoolForm form, ChallengeTopic topic) =>
      '${form.name}::${topic.name}';

  void _clearInMemory() {
    _history.clear();
    _byMode.clear();
    _byModeAndForm.clear();
    _byFormAndTopic.clear();
    _totalSessionsCompleted = 0;
    _bestOverallStreak = 0;
  }

  void _hydrateFromMap(Map<String, dynamic> data) {
    _clearInMemory();

    final rawHistory = data['history'];
    if (rawHistory is List) {
      for (final entry in rawHistory) {
        if (entry is Map) {
          final parsed = _tryParseResult(Map<String, dynamic>.from(entry));
          if (parsed != null) {
            _history.add(parsed);
          }
        }
      }
    }

    _totalSessionsCompleted = math.max(
      (data['totalSessionsCompleted'] as num?)?.toInt() ?? 0,
      _history.length,
    );
    _bestOverallStreak = (data['bestOverallStreak'] as num?)?.toInt() ?? 0;

    if (_history.isNotEmpty) {
      // Iterate oldest -> newest so _mergeStats preserves the newest lastPlayed.
      for (final result in _history.reversed) {
        _applyResultToMaps(result);
        _bestOverallStreak = math.max(_bestOverallStreak, result.bestStreak);
      }
    } else {
      _hydrateMapsFromSaved(data);
    }
  }

  Future<void> load() async {
    final epochAtStart = _mutationEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_mutationEpoch != epochAtStart) {
        _isLoaded = true;
        return;
      }

      String? rawJson = prefs.getString(_activeStorageKey);
      if ((rawJson == null || rawJson.trim().isEmpty) && StorageScope.isGuest) {
        rawJson = prefs.getString(storageKey);
      }

      if (rawJson == null || rawJson.trim().isEmpty) {
        _isLoaded = true;
        return;
      }

      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        _isLoaded = true;
        return;
      }

      _hydrateFromMap(Map<String, dynamic>.from(decoded));
      _isLoaded = true;
      notifyListeners();
    } catch (_) {
      _isLoaded = true;
      notifyListeners();
    }
  }

  Future<void> reloadForActiveScope() async {
    _mutationEpoch++;
    _clearInMemory();
    try {
      final prefs = await SharedPreferences.getInstance();
      String? rawJson = prefs.getString(_activeStorageKey);
      if ((rawJson == null || rawJson.trim().isEmpty) && StorageScope.isGuest) {
        rawJson = prefs.getString(storageKey);
      }
      if (rawJson != null && rawJson.trim().isNotEmpty) {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map) {
          _hydrateFromMap(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {
      // Keep clean empty in-memory state if storage is unavailable.
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  Future<void> applySnapshotForCurrentScope(Map<String, dynamic>? data) async {
    _mutationEpoch++;
    if (data != null && data.isNotEmpty) {
      _hydrateFromMap(data);
    } else {
      _clearInMemory();
    }
    _isLoaded = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeStorageKey, jsonEncode(exportSnapshotJson()));
    } catch (_) {}
  }

  void _hydrateMapsFromSaved(Map<String, dynamic> data) {
    final savedByMode = data['byMode'];
    if (savedByMode is Map) {
      for (final entry in savedByMode.entries) {
        final mode = _parseMode(entry.key.toString());
        if (mode != null && entry.value is Map) {
          _byMode[mode] = _statsFromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final savedByModeForm = data['byModeAndForm'];
    if (savedByModeForm is Map) {
      for (final entry in savedByModeForm.entries) {
        if (entry.value is Map) {
          _byModeAndForm[entry.key.toString()] = _statsFromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final savedByFormTopic = data['byFormAndTopic'];
    if (savedByFormTopic is Map) {
      for (final entry in savedByFormTopic.entries) {
        if (entry.value is Map) {
          _byFormAndTopic[entry.key.toString()] = _statsFromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }
  }

  ChallengeModeStats _mergeStats(
    ChallengeModeStats current,
    ChallengeResult result,
  ) {
    final accuracyInt = result.accuracyPercent;
    final isBetterScoreRun = !current.hasPlayed ||
        accuracyInt > current.bestAccuracyPercent ||
        (accuracyInt == current.bestAccuracyPercent &&
            result.score >= current.bestScore);

    return ChallengeModeStats(
      attempts: current.attempts + 1,
      bestScore: isBetterScoreRun ? result.score : current.bestScore,
      bestTotal: isBetterScoreRun ? result.totalQuestions : current.bestTotal,
      bestAccuracyPercent: math.max(current.bestAccuracyPercent, accuracyInt),
      bestStreak: math.max(current.bestStreak, result.bestStreak),
      lastPlayed: result.completedAt,
    );
  }

  void _applyResultToMaps(ChallengeResult result) {
    final mode = result.config.mode;
    final form = result.config.form;
    final topic = result.config.topic;

    _byMode[mode] = _mergeStats(
      _byMode[mode] ?? ChallengeModeStats.empty,
      result,
    );

    final mfKey = _modeFormKey(mode, form);
    _byModeAndForm[mfKey] = _mergeStats(
      _byModeAndForm[mfKey] ?? ChallengeModeStats.empty,
      result,
    );

    if (topic != null) {
      final ftKey = _formTopicKey(form, topic);
      _byFormAndTopic[ftKey] = _mergeStats(
        _byFormAndTopic[ftKey] ?? ChallengeModeStats.empty,
        result,
      );
    }
  }

  void recordResult(ChallengeResult result) {
    _mutationEpoch++;
    _history.insert(0, result);
    _totalSessionsCompleted += 1;
    _bestOverallStreak = math.max(_bestOverallStreak, result.bestStreak);
    _applyResultToMaps(result);

    notifyListeners();
    unawaited(_persist());
  }

  void reset() {
    unawaited(resetAsync());
  }

  Future<void> resetAsync({bool syncToCloud = true}) async {
    _mutationEpoch++;
    _clearInMemory();
    _isLoaded = true;

    notifyListeners();
    await _clearPersisted(syncToCloud: syncToCloud);
  }

  Future<void> _clearPersisted({bool syncToCloud = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeStorageKey);
      if (StorageScope.isGuest) {
        await prefs.remove(storageKey);
      }
    } catch (_) {}

    if (syncToCloud &&
        identical(this, ChallengeSessionStore.instance) &&
        !StorageScope.isGuest) {
      unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
    }
  }

  Map<String, dynamic> exportSnapshotJson() {
    return <String, dynamic>{
      'totalSessionsCompleted': _totalSessionsCompleted,
      'bestOverallStreak': _bestOverallStreak,
      'history': _history.map(_resultToJson).toList(),
      'byMode': <String, dynamic>{
        for (final entry in _byMode.entries)
          entry.key.name: _statsToJson(entry.value),
      },
      'byModeAndForm': <String, dynamic>{
        for (final entry in _byModeAndForm.entries)
          entry.key: _statsToJson(entry.value),
      },
      'byFormAndTopic': <String, dynamic>{
        for (final entry in _byFormAndTopic.entries)
          entry.key: _statsToJson(entry.value),
      },
    };
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeStorageKey, jsonEncode(exportSnapshotJson()));
    } catch (_) {}

    if (identical(this, ChallengeSessionStore.instance) &&
        !StorageScope.isGuest) {
      unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
    }
  }

  Map<String, dynamic> _resultToJson(ChallengeResult r) {
    return <String, dynamic>{
      'score': r.score,
      'totalQuestions': r.totalQuestions,
      'bestStreak': r.bestStreak,
      'finalAdaptiveLevel': r.finalAdaptiveLevel,
      'elapsedSeconds': r.elapsed.inSeconds,
      'completedAt': r.completedAt.toIso8601String(),
      'config': <String, dynamic>{
        'mode': r.config.mode.name,
        'form': r.config.form.name,
        'topic': r.config.topic?.name,
        'questionCount': r.config.questionCount,
        'timerEnabled': r.config.timerEnabled,
        'secondsPerQuestion': r.config.secondsPerQuestion,
      },
    };
  }

  ChallengeResult? _tryParseResult(Map<String, dynamic> json) {
    try {
      final rawConfig = json['config'];
      if (rawConfig is! Map) return null;
      final cfg = Map<String, dynamic>.from(rawConfig);

      final mode = _parseMode(cfg['mode']?.toString());
      final form = _parseForm(cfg['form']?.toString());
      if (mode == null || form == null) return null;

      final topic = cfg['topic'] == null
          ? null
          : _parseTopic(cfg['topic'].toString());

      final score = (json['score'] as num?)?.toInt() ?? 0;
      final totalQuestions = (json['totalQuestions'] as num?)?.toInt() ?? 0;
      final bestStreak = (json['bestStreak'] as num?)?.toInt() ?? 0;
      final finalAdaptiveLevel =
          ((json['finalAdaptiveLevel'] as num?)?.toInt() ?? 1).clamp(1, 3);
      final elapsedSeconds = (json['elapsedSeconds'] as num?)?.toInt() ?? 0;
      final completedAt =
          DateTime.tryParse(json['completedAt']?.toString() ?? '') ??
              DateTime.now();

      final config = ChallengeConfig(
        mode: mode,
        form: form,
        topic: topic,
        questionCount: (cfg['questionCount'] as num?)?.toInt() ?? totalQuestions,
        timerEnabled: (cfg['timerEnabled'] as bool?) ?? true,
        secondsPerQuestion: (cfg['secondsPerQuestion'] as num?)?.toInt() ?? 45,
      );

      return ChallengeResult(
        config: config,
        score: score,
        totalQuestions: totalQuestions,
        bestStreak: bestStreak,
        finalAdaptiveLevel: finalAdaptiveLevel,
        elapsed: Duration(seconds: elapsedSeconds),
        outcomes: const <ChallengeQuestionOutcome>[],
        completedAt: completedAt,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _statsToJson(ChallengeModeStats s) {
    return <String, dynamic>{
      'attempts': s.attempts,
      'bestScore': s.bestScore,
      'bestTotal': s.bestTotal,
      'bestAccuracyPercent': s.bestAccuracyPercent,
      'bestStreak': s.bestStreak,
      'lastPlayed': s.lastPlayed?.toIso8601String(),
    };
  }

  ChallengeModeStats _statsFromJson(Map<String, dynamic> json) {
    return ChallengeModeStats(
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      bestTotal: (json['bestTotal'] as num?)?.toInt() ?? 0,
      bestAccuracyPercent: (json['bestAccuracyPercent'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      lastPlayed: DateTime.tryParse(json['lastPlayed']?.toString() ?? ''),
    );
  }

  ChallengeMode? _parseMode(String? name) {
    if (name == null) return null;
    for (final m in ChallengeMode.values) {
      if (m.name == name) return m;
    }
    return null;
  }

  SchoolForm? _parseForm(String? name) {
    if (name == null) return null;
    for (final f in SchoolForm.values) {
      if (f.name == name) return f;
    }
    return null;
  }

  ChallengeTopic? _parseTopic(String? name) {
    if (name == null) return null;
    for (final t in ChallengeTopic.values) {
      if (t.name == name) return t;
    }
    return null;
  }
}
