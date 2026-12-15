import 'dart:math';

import '../models/challenge_models.dart';
import 'adaptive_question_generator.dart';

class AdaptiveUpdate {
  final int previousLevel;
  final int newLevel;
  final int currentStreak;
  final int bestStreak;
  final String? feedback;

  const AdaptiveUpdate({
    required this.previousLevel,
    required this.newLevel,
    required this.currentStreak,
    required this.bestStreak,
    this.feedback,
  });

  bool get leveledUp => newLevel > previousLevel;
  bool get leveledDown => newLevel < previousLevel;
  bool get levelChanged => newLevel != previousLevel;
}

class AdaptiveTracker {
  static const int minLevel = 1;
  static const int maxLevel = 3;
  static const int correctStreakToLevelUp = 2;
  static const int wrongStreakToLevelDown = 2;

  int _level;
  int _currentStreak = 0;
  int _bestStreak = 0;
  int _consecutiveCorrectNoHint = 0;
  int _consecutiveWrong = 0;
  String? _lastFeedback;

  AdaptiveTracker({int initialLevel = minLevel})
      : _level = initialLevel.clamp(minLevel, maxLevel);

  int get level => _level;
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;
  int get consecutiveCorrectNoHint => _consecutiveCorrectNoHint;
  int get consecutiveWrong => _consecutiveWrong;
  String? get lastFeedback => _lastFeedback;

  AdaptiveUpdate recordAnswer({
    required bool isCorrect,
    required bool usedHint,
  }) {
    final previousLevel = _level;
    String? feedback;

    if (isCorrect) {
      _currentStreak++;
      if (_currentStreak > _bestStreak) {
        _bestStreak = _currentStreak;
      }
      _consecutiveWrong = 0;

      if (usedHint) {
        _consecutiveCorrectNoHint = 0;
      } else {
        _consecutiveCorrectNoHint++;
        if (_consecutiveCorrectNoHint >= correctStreakToLevelUp) {
          if (_level < maxLevel) {
            _level = (_level + 1).clamp(minLevel, maxLevel);
            feedback = 'Level up! Difficulty increased to Level $_level';
          }
          _consecutiveCorrectNoHint = 0;
        }
      }
    } else {
      _currentStreak = 0;
      _consecutiveCorrectNoHint = 0;
      _consecutiveWrong++;

      if (_consecutiveWrong >= wrongStreakToLevelDown) {
        if (_level > minLevel) {
          _level = (_level - 1).clamp(minLevel, maxLevel);
          feedback = 'Adjusted to Level $_level to reinforce fundamentals';
        }
        _consecutiveWrong = 0;
      }
    }

    _lastFeedback = feedback;

    return AdaptiveUpdate(
      previousLevel: previousLevel,
      newLevel: _level,
      currentStreak: _currentStreak,
      bestStreak: _bestStreak,
      feedback: feedback,
    );
  }

  void reset({int initialLevel = minLevel}) {
    _level = initialLevel.clamp(minLevel, maxLevel);
    _currentStreak = 0;
    _bestStreak = 0;
    _consecutiveCorrectNoHint = 0;
    _consecutiveWrong = 0;
    _lastFeedback = null;
  }
}

class ChallengeEngine {
  static List<ChallengeQuestion> buildSessionQuestions({
    required ChallengeConfig config,
    required List<ChallengeQuestion> bank,
    Random? random,
  }) {
    final rng = random ?? Random();
    final count = config.questionCount;
    if (count <= 0) {
      return const [];
    }

    if (config.mode == ChallengeMode.topicChallenge && config.topic == null) {
      throw ArgumentError.value(
        config.topic,
        'config.topic',
        'Topic is required for topicChallenge',
      );
    }

    final pool = bank.where((q) {
      if (q.form != config.form) return false;
      if (config.mode == ChallengeMode.topicChallenge &&
          q.topic != config.topic) {
        return false;
      }
      return true;
    }).toList();

    if (pool.isEmpty) {
      return const [];
    }

    switch (config.mode) {
      case ChallengeMode.topicChallenge:
        return _buildTopicChallengeQuestions(pool, count, rng);
      case ChallengeMode.mixedChallenge:
        return _buildMixedChallengeQuestions(pool, count, rng);
      case ChallengeMode.quickPractice:
        return _buildQuickPracticeQuestions(pool, count, rng);
    }
  }

  /// Picks or generates the next question adapted to [targetDifficulty] (`1..3`).
  /// Defaults [useGenerator] to `false` for deterministic bank-based selection
  /// (respecting [form], [topic], [usedIds], and nearest-difficulty fallback),
  /// invoking [AdaptiveQuestionGenerator] only when [useGenerator] is `true`.
  static ChallengeQuestion? pickNextAdaptiveQuestion({
    required SchoolForm form,
    required int targetDifficulty,
    required Set<String> usedIds,
    required List<ChallengeQuestion> bank,
    ChallengeTopic? topic,
    Random? random,
    AdaptiveQuestionGenerator? generator,
    bool useGenerator = false,
  }) {
    final rng = random ?? Random();
    final clampedTarget = targetDifficulty.clamp(1, 3);

    if (useGenerator) {
      final activeGenerator = generator ?? AdaptiveQuestionGenerator(random: rng);
      final resolvedTopic = topic ??
          _inferTopicFromBank(
            form: form,
            usedIds: usedIds,
            bank: bank,
            rng: rng,
          );

      if (resolvedTopic != null) {
        for (var attempt = 0; attempt < 6; attempt++) {
          final generated = activeGenerator.generate(
            form: form,
            topic: resolvedTopic,
            level: clampedTarget,
          );
          if (!usedIds.contains(generated.id)) {
            return generated;
          }
        }
      }
    }

    final candidates = bank.where((q) {
      if (q.form != form) return false;
      if (topic != null && q.topic != topic) return false;
      return !usedIds.contains(q.id);
    }).toList();

    if (candidates.isEmpty) {
      return null;
    }

    for (var distance = 0; distance <= 2; distance++) {
      final atDistance = candidates
          .where(
            (q) => (q.difficulty.clamp(1, 3) - clampedTarget).abs() == distance,
          )
          .toList();
      if (atDistance.isNotEmpty) {
        return atDistance[rng.nextInt(atDistance.length)];
      }
    }

    return candidates[rng.nextInt(candidates.length)];
  }

  static ChallengeTopic? _inferTopicFromBank({
    required SchoolForm form,
    required Set<String> usedIds,
    required List<ChallengeQuestion> bank,
    required Random rng,
  }) {
    final unusedFormQuestions = bank
        .where((q) => q.form == form && !usedIds.contains(q.id))
        .toList();
    if (unusedFormQuestions.isNotEmpty) {
      return unusedFormQuestions[rng.nextInt(unusedFormQuestions.length)].topic;
    }
    if (ChallengeTopic.values.isNotEmpty) {
      return ChallengeTopic.values[rng.nextInt(ChallengeTopic.values.length)];
    }
    return null;
  }

  static List<ChallengeQuestion> _buildTopicChallengeQuestions(
    List<ChallengeQuestion> pool,
    int count,
    Random rng,
  ) {
    final buckets = _shuffledDifficultyBuckets(pool, rng);
    final targetDifficulties = _linearlyScaledDifficulties(count);
    final selected = <ChallengeQuestion>[];

    for (final target in targetDifficulties) {
      final picked = _takeFromNearestBucket(buckets, target);
      if (picked != null) {
        selected.add(picked);
      } else {
        break;
      }
    }

    if (selected.length < count) {
      final recycle = List<ChallengeQuestion>.from(pool)..shuffle(rng);
      recycle.sort((a, b) => a.difficulty.compareTo(b.difficulty));
      var index = 0;
      while (selected.length < count) {
        selected.add(recycle[index % recycle.length]);
        index++;
      }
    }

    final grouped = <int, List<ChallengeQuestion>>{
      1: [],
      2: [],
      3: [],
    };
    for (final q in selected) {
      grouped[q.difficulty.clamp(1, 3)]!.add(q);
    }

    return [
      ...grouped[1]!,
      ...grouped[2]!,
      ...grouped[3]!,
    ];
  }

  static List<ChallengeQuestion> _buildMixedChallengeQuestions(
    List<ChallengeQuestion> pool,
    int count,
    Random rng,
  ) {
    final topicBuckets = <ChallengeTopic, Map<int, List<ChallengeQuestion>>>{};
    for (final topic in ChallengeTopic.values) {
      final topicQuestions = pool.where((q) => q.topic == topic).toList();
      if (topicQuestions.isNotEmpty) {
        topicBuckets[topic] = _shuffledDifficultyBuckets(topicQuestions, rng);
      }
    }

    final topics = topicBuckets.keys.toList()..shuffle(rng);
    final topicPickCounts = {for (final t in topics) t: 0};
    final globalDiffCounts = {1: 0, 2: 0, 3: 0};
    final topicDiffCounts = {
      for (final t in topics) t: {1: 0, 2: 0, 3: 0},
    };

    final selected = <ChallengeQuestion>[];

    while (selected.length < count) {
      final availableTopics = topics
          .where((t) => _hasAnyInBuckets(topicBuckets[t]!))
          .toList();
      if (availableTopics.isEmpty) {
        break;
      }

      availableTopics.sort(
        (a, b) => topicPickCounts[a]!.compareTo(topicPickCounts[b]!),
      );
      final minTopicCount = topicPickCounts[availableTopics.first]!;
      final tiedTopics = availableTopics
          .where((t) => topicPickCounts[t] == minTopicCount)
          .toList();
      final chosenTopic = tiedTopics[rng.nextInt(tiedTopics.length)];

      final buckets = topicBuckets[chosenTopic]!;
      final availableDiffs = [1, 2, 3]
          .where((d) => buckets[d]!.isNotEmpty)
          .toList();

      availableDiffs.sort((a, b) {
        final topicCmp =
            topicDiffCounts[chosenTopic]![a]!.compareTo(
              topicDiffCounts[chosenTopic]![b]!,
            );
        if (topicCmp != 0) return topicCmp;
        return globalDiffCounts[a]!.compareTo(globalDiffCounts[b]!);
      });

      final bestTopicDiff = topicDiffCounts[chosenTopic]![availableDiffs.first]!;
      final bestGlobalDiff = globalDiffCounts[availableDiffs.first]!;
      final tiedDiffs = availableDiffs.where((d) {
        return topicDiffCounts[chosenTopic]![d] == bestTopicDiff &&
            globalDiffCounts[d] == bestGlobalDiff;
      }).toList();
      final chosenDiff = tiedDiffs[rng.nextInt(tiedDiffs.length)];

      final question = buckets[chosenDiff]!.removeLast();
      selected.add(question);
      topicPickCounts[chosenTopic] = topicPickCounts[chosenTopic]! + 1;
      topicDiffCounts[chosenTopic]![chosenDiff] =
          topicDiffCounts[chosenTopic]![chosenDiff]! + 1;
      globalDiffCounts[chosenDiff] = globalDiffCounts[chosenDiff]! + 1;
    }

    if (selected.length < count) {
      final recycle = List<ChallengeQuestion>.from(pool)..shuffle(rng);
      var index = 0;
      while (selected.length < count) {
        selected.add(recycle[index % recycle.length]);
        index++;
      }
    }

    selected.shuffle(rng);
    return selected;
  }

  static List<ChallengeQuestion> _buildQuickPracticeQuestions(
    List<ChallengeQuestion> pool,
    int count,
    Random rng,
  ) {
    final usedIds = <String>{};
    final selected = <ChallengeQuestion>[];

    final targetSequence = [1, 1, 2, 2, 3];
    final topics = ChallengeTopic.values.toList()..shuffle(rng);

    for (var i = 0; i < count; i++) {
      final targetDiff = i < targetSequence.length
          ? targetSequence[i]
          : ((i % 3) + 1);

      ChallengeQuestion? picked;
      for (var tIdx = 0; tIdx < topics.length; tIdx++) {
        final preferredTopic = topics[(i + tIdx) % topics.length];
        picked = pickNextAdaptiveQuestion(
          form: pool.first.form,
          targetDifficulty: targetDiff,
          usedIds: usedIds,
          bank: pool,
          topic: preferredTopic,
          random: rng,
          useGenerator: false,
        );
        if (picked != null && picked.difficulty == targetDiff) {
          break;
        }
      }

      picked ??= pickNextAdaptiveQuestion(
        form: pool.first.form,
        targetDifficulty: targetDiff,
        usedIds: usedIds,
        bank: pool,
        random: rng,
        useGenerator: false,
      );

      if (picked != null) {
        usedIds.add(picked.id);
        selected.add(picked);
      } else {
        break;
      }
    }

    if (selected.length < count) {
      final recycle = List<ChallengeQuestion>.from(pool)..shuffle(rng);
      var index = 0;
      while (selected.length < count) {
        selected.add(recycle[index % recycle.length]);
        index++;
      }
    }

    return selected;
  }

  static List<int> _linearlyScaledDifficulties(int count) {
    final base = count ~/ 3;
    final remainder = count % 3;
    final easyCount = base + (remainder >= 1 ? 1 : 0);
    final mediumCount = base + (remainder >= 2 ? 1 : 0);
    final hardCount = base;

    return [
      ...List.filled(easyCount, 1),
      ...List.filled(mediumCount, 2),
      ...List.filled(hardCount, 3),
    ];
  }

  static Map<int, List<ChallengeQuestion>> _shuffledDifficultyBuckets(
    List<ChallengeQuestion> questions,
    Random rng,
  ) {
    final buckets = <int, List<ChallengeQuestion>>{
      1: [],
      2: [],
      3: [],
    };
    for (final q in questions) {
      buckets[q.difficulty.clamp(1, 3)]!.add(q);
    }
    for (final bucket in buckets.values) {
      bucket.shuffle(rng);
    }
    return buckets;
  }

  static ChallengeQuestion? _takeFromNearestBucket(
    Map<int, List<ChallengeQuestion>> buckets,
    int targetDifficulty,
  ) {
    for (var distance = 0; distance <= 2; distance++) {
      final lower = targetDifficulty - distance;
      if (lower >= 1 && buckets[lower]!.isNotEmpty) {
        return buckets[lower]!.removeLast();
      }
      if (distance > 0) {
        final higher = targetDifficulty + distance;
        if (higher <= 3 && buckets[higher]!.isNotEmpty) {
          return buckets[higher]!.removeLast();
        }
      }
    }
    return null;
  }

  static bool _hasAnyInBuckets(Map<int, List<ChallengeQuestion>> buckets) {
    return buckets[1]!.isNotEmpty ||
        buckets[2]!.isNotEmpty ||
        buckets[3]!.isNotEmpty;
  }
}