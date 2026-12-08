import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/challenge_models.dart';

class ChallengeSessionStore extends ChangeNotifier {
  static final ChallengeSessionStore instance = ChallengeSessionStore();

  ChallengeSessionStore();

  final Map<ChallengeMode, ChallengeModeStats> _modeStats = {};
  final Map<(ChallengeMode, SchoolForm), ChallengeModeStats> _modeFormStats = {};
  final Map<(SchoolForm, ChallengeTopic), ChallengeModeStats> _topicStats = {};

  int _totalSessionsCompleted = 0;
  int _bestOverallStreak = 0;

  int get totalSessionsCompleted => _totalSessionsCompleted;
  int get bestOverallStreak => _bestOverallStreak;

  void recordResult(ChallengeResult result) {
    _totalSessionsCompleted++;
    _bestOverallStreak = max(_bestOverallStreak, result.bestStreak);

    final mode = result.config.mode;
    final form = result.config.form;

    _modeStats[mode] = _mergeStats(_modeStats[mode], result);
    _modeFormStats[(mode, form)] = _mergeStats(
      _modeFormStats[(mode, form)],
      result,
    );

    final topic = result.config.topic;
    if (topic != null) {
      _topicStats[(form, topic)] = _mergeStats(
        _topicStats[(form, topic)],
        result,
      );
    }

    notifyListeners();
  }

  ChallengeModeStats statsForMode(ChallengeMode mode, {SchoolForm? form}) {
    if (form == null) {
      return _modeStats[mode] ?? ChallengeModeStats.empty;
    }
    return _modeFormStats[(mode, form)] ?? ChallengeModeStats.empty;
  }

  ChallengeModeStats statsForTopic(SchoolForm form, ChallengeTopic topic) {
    return _topicStats[(form, topic)] ?? ChallengeModeStats.empty;
  }

  void reset() {
    _modeStats.clear();
    _modeFormStats.clear();
    _topicStats.clear();
    _totalSessionsCompleted = 0;
    _bestOverallStreak = 0;
    notifyListeners();
  }

  ChallengeModeStats _mergeStats(
    ChallengeModeStats? previous,
    ChallengeResult result,
  ) {
    final base = previous ?? ChallengeModeStats.empty;
    final accuracy = result.accuracyPercent;
    final isBetterScoreRun = !base.hasPlayed ||
        accuracy > base.bestAccuracyPercent ||
        (accuracy == base.bestAccuracyPercent &&
            result.score > base.bestScore);

    return ChallengeModeStats(
      attempts: base.attempts + 1,
      bestScore: isBetterScoreRun ? result.score : base.bestScore,
      bestTotal: isBetterScoreRun ? result.totalQuestions : base.bestTotal,
      bestAccuracyPercent: max(base.bestAccuracyPercent, accuracy),
      bestStreak: max(base.bestStreak, result.bestStreak),
      lastPlayed: result.completedAt,
    );
  }
}
