import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/services/challenge_engine.dart';
import 'package:mathmash/services/challenge_session_store.dart';

List<ChallengeQuestion> _buildTestBank({
  List<SchoolForm> forms = SchoolForm.values,
  int perDifficultyPerTopic = 5,
}) {
  final questions = <ChallengeQuestion>[];
  for (final form in forms) {
    for (final topic in ChallengeTopic.values) {
      for (var difficulty = 1; difficulty <= 3; difficulty++) {
        for (var i = 1; i <= perDifficultyPerTopic; i++) {
          questions.add(
            ChallengeQuestion(
              id: '${form.shortLabel}_${topic.id}_${difficulty}_$i',
              form: form,
              topic: topic,
              difficulty: difficulty,
              prompt: 'Question $i for ${form.label} ${topic.title} L$difficulty',
              options: const ['A', 'B', 'C', 'D'],
              correctIndex: 0,
              hint: 'Hint',
              explanation: 'Explanation',
            ),
          );
        }
      }
    }
  }
  return questions;
}

ChallengeResult _makeResult({
  required ChallengeConfig config,
  required int score,
  required int totalQuestions,
  required int bestStreak,
  int finalAdaptiveLevel = 2,
  DateTime? completedAt,
}) {
  return ChallengeResult(
    config: config,
    score: score,
    totalQuestions: totalQuestions,
    bestStreak: bestStreak,
    finalAdaptiveLevel: finalAdaptiveLevel,
    elapsed: const Duration(seconds: 42),
    outcomes: const [],
    completedAt: completedAt ?? DateTime(2026, 12, 8, 12, 0),
  );
}

void main() {
  group('Challenge models', () {
    test('ChallengeMode extension getters match contract', () {
      expect(ChallengeMode.quickPractice.id, 'quick_practice');
      expect(ChallengeMode.quickPractice.title, 'Quick practice');
      expect(ChallengeMode.quickPractice.defaultQuestionCount, 5);
      expect(ChallengeMode.quickPractice.description, isNotEmpty);

      expect(ChallengeMode.topicChallenge.id, 'topic_challenge');
      expect(ChallengeMode.topicChallenge.title, 'Topic challenge');
      expect(ChallengeMode.topicChallenge.defaultQuestionCount, 15);
      expect(ChallengeMode.topicChallenge.description, isNotEmpty);

      expect(ChallengeMode.mixedChallenge.id, 'mixed_challenge');
      expect(ChallengeMode.mixedChallenge.title, 'Mixed challenge');
      expect(ChallengeMode.mixedChallenge.defaultQuestionCount, 20);
      expect(ChallengeMode.mixedChallenge.description, isNotEmpty);
    });

    test('SchoolForm extension getters match contract', () {
      expect(SchoolForm.form1.number, 1);
      expect(SchoolForm.form1.label, 'Form 1');
      expect(SchoolForm.form1.shortLabel, 'F1');

      expect(SchoolForm.form2.number, 2);
      expect(SchoolForm.form2.label, 'Form 2');
      expect(SchoolForm.form2.shortLabel, 'F2');

      expect(SchoolForm.form3.number, 3);
      expect(SchoolForm.form3.label, 'Form 3');
      expect(SchoolForm.form3.shortLabel, 'F3');
    });

    test('ChallengeTopic extension getters match learning map topics', () {
      expect(ChallengeTopic.meetAlgebra.id, 'meet_algebra');
      expect(ChallengeTopic.meetAlgebra.title, 'Meet Algebra');
      expect(
        ChallengeTopic.meetAlgebra.subtitle,
        'Discover variables and constants',
      );
      expect(ChallengeTopic.meetAlgebra.difficultyTag, 'Beginner');

      expect(ChallengeTopic.algebraicTerms.id, 'algebraic_terms');
      expect(ChallengeTopic.algebraicTerms.title, 'Algebraic Terms');
      expect(
        ChallengeTopic.algebraicTerms.subtitle,
        'Understand coefficients and terms',
      );
      expect(ChallengeTopic.algebraicTerms.difficultyTag, 'Beginner');

      expect(ChallengeTopic.algebraicExpressions.id, 'algebraic_expressions');
      expect(
        ChallengeTopic.algebraicExpressions.title,
        'Algebraic Expressions',
      );
      expect(
        ChallengeTopic.algebraicExpressions.subtitle,
        'Write and evaluate expressions',
      );
      expect(
        ChallengeTopic.algebraicExpressions.difficultyTag,
        'Intermediate',
      );

      expect(
        ChallengeTopic.simplifyingExpressions.id,
        'simplifying_expressions',
      );
      expect(
        ChallengeTopic.simplifyingExpressions.title,
        'Simplifying Expressions',
      );
      expect(
        ChallengeTopic.simplifyingExpressions.subtitle,
        'Combine like terms',
      );
      expect(
        ChallengeTopic.simplifyingExpressions.difficultyTag,
        'Intermediate',
      );

      expect(ChallengeTopic.linearEquations.id, 'linear_equations');
      expect(ChallengeTopic.linearEquations.title, 'Linear Equations');
      expect(
        ChallengeTopic.linearEquations.subtitle,
        'Understand equality and equations',
      );
      expect(ChallengeTopic.linearEquations.difficultyTag, 'Advanced');
    });

    test('ChallengeConfig defaults, copyWith, and ChallengeResult accuracy', () {
      const config = ChallengeConfig(
        mode: ChallengeMode.topicChallenge,
        form: SchoolForm.form1,
        topic: ChallengeTopic.linearEquations,
        questionCount: 15,
      );
      expect(config.timerEnabled, isFalse);
      expect(config.secondsPerQuestion, 45);

      final updated = config.copyWith(
        mode: ChallengeMode.mixedChallenge,
        clearTopic: true,
        questionCount: 20,
        timerEnabled: true,
        secondsPerQuestion: 30,
      );
      expect(updated.mode, ChallengeMode.mixedChallenge);
      expect(updated.topic, isNull);
      expect(updated.questionCount, 20);
      expect(updated.timerEnabled, isTrue);
      expect(updated.secondsPerQuestion, 30);

      final result = _makeResult(
        config: config,
        score: 11,
        totalQuestions: 15,
        bestStreak: 4,
      );
      expect(result.accuracyPercent, 73);

      final zeroResult = _makeResult(
        config: config,
        score: 0,
        totalQuestions: 0,
        bestStreak: 0,
      );
      expect(zeroResult.accuracyPercent, 0);

      expect(ChallengeModeStats.empty.hasPlayed, isFalse);
      expect(difficultyLabel(1), 'Easy');
      expect(difficultyLabel(2), 'Medium');
      expect(difficultyLabel(3), 'Hard');
    });
  });

  group('AdaptiveTracker', () {
    test('levels up after 2 consecutive unhinted correct answers', () {
      final tracker = AdaptiveTracker();
      expect(tracker.level, 1);

      final first = tracker.recordAnswer(isCorrect: true, usedHint: false);
      expect(first.previousLevel, 1);
      expect(first.newLevel, 1);
      expect(first.currentStreak, 1);
      expect(first.bestStreak, 1);
      expect(first.feedback, isNull);
      expect(tracker.consecutiveCorrectNoHint, 1);

      final second = tracker.recordAnswer(isCorrect: true, usedHint: false);
      expect(second.previousLevel, 1);
      expect(second.newLevel, 2);
      expect(second.leveledUp, isTrue);
      expect(second.currentStreak, 2);
      expect(second.bestStreak, 2);
      expect(second.feedback, contains('Level 2'));
      expect(tracker.level, 2);
      expect(tracker.consecutiveCorrectNoHint, 0);
    });

    test('hinted correct answer keeps streak but does not advance level', () {
      final tracker = AdaptiveTracker();

      tracker.recordAnswer(isCorrect: true, usedHint: false);
      expect(tracker.consecutiveCorrectNoHint, 1);

      final hinted = tracker.recordAnswer(isCorrect: true, usedHint: true);
      expect(hinted.newLevel, 1);
      expect(hinted.currentStreak, 2);
      expect(hinted.bestStreak, 2);
      expect(hinted.feedback, isNull);
      expect(tracker.consecutiveCorrectNoHint, 0);

      // Needs 2 fresh unhinted correct answers after a hint.
      final afterHint1 = tracker.recordAnswer(isCorrect: true, usedHint: false);
      expect(afterHint1.newLevel, 1);
      final afterHint2 = tracker.recordAnswer(isCorrect: true, usedHint: false);
      expect(afterHint2.newLevel, 2);
    });

    test('levels down after 2 consecutive wrong answers and clamps 1..3', () {
      final tracker = AdaptiveTracker();

      // Advance to Level 3 (2 + 2 = 4 unhinted correct answers).
      for (var i = 0; i < 4; i++) {
        tracker.recordAnswer(isCorrect: true, usedHint: false);
      }
      expect(tracker.level, 3);
      expect(tracker.bestStreak, 4);

      // Extra correct answers at Level 3 stay clamped at 3 with no level-up banner.
      final atCap1 = tracker.recordAnswer(isCorrect: true, usedHint: false);
      final atCap2 = tracker.recordAnswer(isCorrect: true, usedHint: false);
      expect(atCap1.newLevel, 3);
      expect(atCap2.newLevel, 3);
      expect(atCap2.feedback, isNull);

      // 1 wrong answer resets streak but does not step down yet.
      final wrong1 = tracker.recordAnswer(isCorrect: false, usedHint: false);
      expect(wrong1.newLevel, 3);
      expect(wrong1.currentStreak, 0);
      expect(wrong1.bestStreak, 6);
      expect(tracker.consecutiveWrong, 1);

      // 2nd consecutive wrong steps down to Level 2.
      final wrong2 = tracker.recordAnswer(isCorrect: false, usedHint: false);
      expect(wrong2.previousLevel, 3);
      expect(wrong2.newLevel, 2);
      expect(wrong2.leveledDown, isTrue);
      expect(wrong2.feedback, contains('Level 2'));
      expect(tracker.consecutiveWrong, 0);

      // 2 more wrong steps down to Level 1, then stays clamped at 1.
      tracker.recordAnswer(isCorrect: false, usedHint: false);
      final toOne = tracker.recordAnswer(isCorrect: false, usedHint: false);
      expect(toOne.newLevel, 1);

      tracker.recordAnswer(isCorrect: false, usedHint: false);
      final atFloor = tracker.recordAnswer(isCorrect: false, usedHint: false);
      expect(atFloor.newLevel, 1);
      expect(atFloor.feedback, isNull);
    });
  });

  group('ChallengeEngine', () {
    final fullBank = _buildTestBank();

    test('topicChallenge scales linearly 1 -> 2 -> 3 for 15 questions', () {
      const config = ChallengeConfig(
        mode: ChallengeMode.topicChallenge,
        form: SchoolForm.form2,
        topic: ChallengeTopic.algebraicExpressions,
        questionCount: 15,
      );

      final session = ChallengeEngine.buildSessionQuestions(
        config: config,
        bank: fullBank,
        random: Random(42),
      );

      expect(session.length, 15);
      expect(session.every((q) => q.form == SchoolForm.form2), isTrue);
      expect(
        session.every((q) => q.topic == ChallengeTopic.algebraicExpressions),
        isTrue,
      );
      expect(session.map((q) => q.id).toSet().length, 15);
      expect(
        session.map((q) => q.difficulty).toList(),
        [1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3],
      );

      // Different seed should vary order within buckets.
      final session2 = ChallengeEngine.buildSessionQuestions(
        config: config,
        bank: fullBank,
        random: Random(99),
      );
      expect(
        session.map((q) => q.id).toList(),
        isNot(equals(session2.map((q) => q.id).toList())),
      );
    });

    test('topicChallenge handles arbitrary counts and scarce difficulty buckets', () {
      for (final count in [1, 2, 4, 7, 10]) {
        final session = ChallengeEngine.buildSessionQuestions(
          config: ChallengeConfig(
            mode: ChallengeMode.topicChallenge,
            form: SchoolForm.form1,
            topic: ChallengeTopic.meetAlgebra,
            questionCount: count,
          ),
          bank: fullBank,
          random: Random(count),
        );
        expect(session.length, count);
        for (var i = 1; i < session.length; i++) {
          expect(
            session[i].difficulty >= session[i - 1].difficulty,
            isTrue,
            reason: 'Difficulties must be non-decreasing for count=$count',
          );
        }
      }

      // Scarce Medium bucket (only 1 Medium, 7 Easy, 7 Hard): no duplicates, still non-decreasing.
      final scarceBank = [
        for (var i = 1; i <= 7; i++)
          ChallengeQuestion(
            id: 'e_$i',
            form: SchoolForm.form1,
            topic: ChallengeTopic.linearEquations,
            difficulty: 1,
            prompt: 'E$i',
            options: const ['1', '2', '3', '4'],
            correctIndex: 0,
            hint: 'h',
            explanation: 'e',
          ),
        const ChallengeQuestion(
          id: 'm_1',
          form: SchoolForm.form1,
          topic: ChallengeTopic.linearEquations,
          difficulty: 2,
          prompt: 'M1',
          options: ['1', '2', '3', '4'],
          correctIndex: 0,
          hint: 'h',
          explanation: 'e',
        ),
        for (var i = 1; i <= 7; i++)
          ChallengeQuestion(
            id: 'h_$i',
            form: SchoolForm.form1,
            topic: ChallengeTopic.linearEquations,
            difficulty: 3,
            prompt: 'H$i',
            options: const ['1', '2', '3', '4'],
            correctIndex: 0,
            hint: 'h',
            explanation: 'e',
          ),
      ];

      final scarceSession = ChallengeEngine.buildSessionQuestions(
        config: const ChallengeConfig(
          mode: ChallengeMode.topicChallenge,
          form: SchoolForm.form1,
          topic: ChallengeTopic.linearEquations,
          questionCount: 15,
        ),
        bank: scarceBank,
        random: Random(7),
      );
      expect(scarceSession.length, 15);
      expect(scarceSession.map((q) => q.id).toSet().length, 15);
      for (var i = 1; i < scarceSession.length; i++) {
        expect(scarceSession[i].difficulty >= scarceSession[i - 1].difficulty, isTrue);
      }
    });

    test('mixedChallenge spreads fairly across topics and difficulties', () {
      const config = ChallengeConfig(
        mode: ChallengeMode.mixedChallenge,
        form: SchoolForm.form3,
        questionCount: 20,
      );

      final session = ChallengeEngine.buildSessionQuestions(
        config: config,
        bank: fullBank,
        random: Random(123),
      );

      expect(session.length, 20);
      expect(session.every((q) => q.form == SchoolForm.form3), isTrue);
      expect(session.map((q) => q.id).toSet().length, 20);

      final topicCounts = <ChallengeTopic, int>{};
      final diffCounts = <int, int>{};
      for (final q in session) {
        topicCounts[q.topic] = (topicCounts[q.topic] ?? 0) + 1;
        diffCounts[q.difficulty] = (diffCounts[q.difficulty] ?? 0) + 1;
      }

      // 20 questions across 5 topics => 4 per topic.
      expect(topicCounts.length, 5);
      for (final count in topicCounts.values) {
        expect(count, 4);
      }

      // Difficulties 1, 2, 3 should each appear 6 or 7 times in 20 questions.
      expect(diffCounts.keys.toSet(), {1, 2, 3});
      for (final count in diffCounts.values) {
        expect(count, inInclusiveRange(6, 7));
      }
    });

    test('quickPractice builds balanced 5-question pool starting at Level 1', () {
      const config = ChallengeConfig(
        mode: ChallengeMode.quickPractice,
        form: SchoolForm.form1,
        questionCount: 5,
      );

      final session = ChallengeEngine.buildSessionQuestions(
        config: config,
        bank: fullBank,
        random: Random(11),
      );

      expect(session.length, 5);
      expect(session.every((q) => q.form == SchoolForm.form1), isTrue);
      expect(session.map((q) => q.id).toSet().length, 5);
      expect(session.first.difficulty, 1);
      expect(session.map((q) => q.topic).toSet().length, 5);
    });

    test('pickNextAdaptiveQuestion respects form, topic, usedIds, and fallback', () {
      final f1Linear = fullBank
          .where(
            (q) =>
                q.form == SchoolForm.form1 &&
                q.topic == ChallengeTopic.linearEquations,
          )
          .toList();

      // Exact difficulty pick.
      final first = ChallengeEngine.pickNextAdaptiveQuestion(
        form: SchoolForm.form1,
        topic: ChallengeTopic.linearEquations,
        targetDifficulty: 2,
        usedIds: const {},
        bank: fullBank,
        random: Random(1),
      );
      expect(first, isNotNull);
      expect(first!.form, SchoolForm.form1);
      expect(first.topic, ChallengeTopic.linearEquations);
      expect(first.difficulty, 2);

      // Exhaust all difficulty 3 questions in that topic; should fall back to 2.
      final usedHardAndEasy = f1Linear
          .where((q) => q.difficulty == 3 || q.difficulty == 1)
          .map((q) => q.id)
          .toSet();
      final fallbackToMedium = ChallengeEngine.pickNextAdaptiveQuestion(
        form: SchoolForm.form1,
        topic: ChallengeTopic.linearEquations,
        targetDifficulty: 3,
        usedIds: usedHardAndEasy,
        bank: fullBank,
        random: Random(2),
      );
      expect(fallbackToMedium, isNotNull);
      expect(fallbackToMedium!.difficulty, 2);

      // Exhaust all questions in that topic => returns null.
      final allUsed = f1Linear.map((q) => q.id).toSet();
      final exhausted = ChallengeEngine.pickNextAdaptiveQuestion(
        form: SchoolForm.form1,
        topic: ChallengeTopic.linearEquations,
        targetDifficulty: 1,
        usedIds: allUsed,
        bank: fullBank,
      );
      expect(exhausted, isNull);
    });

    test('throws when topicChallenge has null topic and handles empty bank', () {
      expect(
        () => ChallengeEngine.buildSessionQuestions(
          config: const ChallengeConfig(
            mode: ChallengeMode.topicChallenge,
            form: SchoolForm.form1,
            questionCount: 15,
          ),
          bank: fullBank,
        ),
        throwsArgumentError,
      );

      final empty = ChallengeEngine.buildSessionQuestions(
        config: const ChallengeConfig(
          mode: ChallengeMode.quickPractice,
          form: SchoolForm.form1,
          questionCount: 5,
        ),
        bank: const [],
      );
      expect(empty, isEmpty);
    });
  });

  group('ChallengeSessionStore', () {
    test('records mode, form, and topic stats in memory and notifies listeners', () {
      final store = ChallengeSessionStore();
      var notifications = 0;
      store.addListener(() => notifications++);

      expect(store.totalSessionsCompleted, 0);
      expect(store.bestOverallStreak, 0);
      expect(store.statsForMode(ChallengeMode.topicChallenge).hasPlayed, isFalse);

      final topicConfig = const ChallengeConfig(
        mode: ChallengeMode.topicChallenge,
        form: SchoolForm.form1,
        topic: ChallengeTopic.meetAlgebra,
        questionCount: 15,
      );

      store.recordResult(
        _makeResult(
          config: topicConfig,
          score: 10,
          totalQuestions: 15,
          bestStreak: 4,
          completedAt: DateTime(2026, 12, 8, 10, 0),
        ),
      );
      expect(notifications, 1);
      expect(store.totalSessionsCompleted, 1);
      expect(store.bestOverallStreak, 4);

      // Higher accuracy attempt updates best score/accuracy, lower streak keeps best streak.
      store.recordResult(
        _makeResult(
          config: topicConfig,
          score: 14,
          totalQuestions: 15,
          bestStreak: 3,
          completedAt: DateTime(2026, 12, 8, 11, 0),
        ),
      );
      expect(notifications, 2);
      expect(store.totalSessionsCompleted, 2);
      expect(store.bestOverallStreak, 4);

      final overallModeStats = store.statsForMode(ChallengeMode.topicChallenge);
      expect(overallModeStats.hasPlayed, isTrue);
      expect(overallModeStats.attempts, 2);
      expect(overallModeStats.bestScore, 14);
      expect(overallModeStats.bestTotal, 15);
      expect(overallModeStats.bestAccuracyPercent, 93);
      expect(overallModeStats.bestStreak, 4);
      expect(overallModeStats.lastPlayed, DateTime(2026, 12, 8, 11, 0));

      final form1Stats = store.statsForMode(
        ChallengeMode.topicChallenge,
        form: SchoolForm.form1,
      );
      expect(form1Stats.attempts, 2);
      expect(
        store.statsForMode(ChallengeMode.topicChallenge, form: SchoolForm.form2).hasPlayed,
        isFalse,
      );

      final topicStats = store.statsForTopic(
        SchoolForm.form1,
        ChallengeTopic.meetAlgebra,
      );
      expect(topicStats.attempts, 2);
      expect(topicStats.bestScore, 14);
      expect(
        store.statsForTopic(SchoolForm.form1, ChallengeTopic.linearEquations).hasPlayed,
        isFalse,
      );

      // Mixed challenge updates overall/form mode stats and best overall streak.
      store.recordResult(
        _makeResult(
          config: const ChallengeConfig(
            mode: ChallengeMode.mixedChallenge,
            form: SchoolForm.form2,
            questionCount: 20,
          ),
          score: 18,
          totalQuestions: 20,
          bestStreak: 9,
        ),
      );
      expect(store.totalSessionsCompleted, 3);
      expect(store.bestOverallStreak, 9);
      expect(
        store.statsForMode(ChallengeMode.mixedChallenge, form: SchoolForm.form2).bestAccuracyPercent,
        90,
      );

      store.reset();
      expect(notifications, 4);
      expect(store.totalSessionsCompleted, 0);
      expect(store.bestOverallStreak, 0);
      expect(store.statsForMode(ChallengeMode.topicChallenge).hasPlayed, isFalse);
      expect(
        store.statsForTopic(SchoolForm.form1, ChallengeTopic.meetAlgebra).hasPlayed,
        isFalse,
      );
    });
  });
}
