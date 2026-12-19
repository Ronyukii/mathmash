import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/adaptive_progress.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/models/exercise_progress.dart';
import 'package:mathmash/models/user_profile.dart';
import 'package:mathmash/screens/challenges/challenge_session_screen.dart';
import 'package:mathmash/screens/exercises/exercise_screen.dart';
import 'package:mathmash/screens/home/home_screen.dart';
import 'package:mathmash/screens/lessons/algebra_intro_screen.dart';
import 'package:mathmash/screens/progress/progress_tab.dart';
import 'package:mathmash/services/adaptive_learning_service.dart';
import 'package:mathmash/services/adaptive_question_generator.dart';
import 'package:mathmash/services/auth/auth_service.dart';
import 'package:mathmash/services/auth/auth_store.dart';
import 'package:mathmash/services/challenge_session_store.dart';
import 'package:mathmash/services/profile_store.dart';
import 'package:mathmash/services/progress_service.dart';
import 'package:mathmash/services/storage_scope.dart';
import 'package:mathmash/services/sync/cloud_progress_repository.dart';
import 'package:mathmash/services/sync/sync_coordinator.dart';
import 'package:mathmash/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthService implements AuthService {
  _StubAuthService(this._user);

  AuthUser? _user;
  final _controller = StreamController<AuthUser?>.broadcast();

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return AuthResult.failure('Not used');
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    return AuthResult.failure('Not used');
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }
}

class _CountingCloudRepo implements CloudProgressRepository {
  int upsertCalls = 0;
  CloudUserProgress? lastUploaded;

  @override
  bool get isAvailable => true;

  @override
  Future<CloudUserProgress?> fetchUserProgress(String userId) async => null;

  @override
  Future<void> upsertUserProgress(CloudUserProgress progress) async {
    upsertCalls++;
    lastUploaded = progress;
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    StorageScope.setGuest();
    SyncCoordinator.instance.configureForTesting(_CountingCloudRepo());
    AuthStore.instance.configureForTesting(
      authService: _StubAuthService(null),
      syncCoordinator: SyncCoordinator.instance,
    );
    await ProfileStore.instance.resetProfileToDefaults();
    await ChallengeSessionStore.instance.resetAsync(syncToCloud: false);
  });

  tearDown(() async {
    StorageScope.setGuest();
  });

  test(
    'AdaptiveQuestionGenerator avoids 0x distractors and 1x/1y notation across 100 seeds',
    () {
      final badZeroX = RegExp(r'(^|\s)-?0x\b');
      final badOneCoeff = RegExp(r'(^|[^0-9])1[xy]\b');

      for (var seed = 0; seed < 100; seed++) {
        final gen = AdaptiveQuestionGenerator(random: Random(seed));
        for (final topic in ChallengeTopic.values) {
          for (var level = 1; level <= 3; level++) {
            final q = gen.generate(
              form: SchoolForm.form1,
              topic: topic,
              level: level,
            );
            expect(q.options.length, 4);
            expect(q.options.toSet().length, 4);
            expect(q.correctIndex, inInclusiveRange(0, 3));
            expect(badZeroX.hasMatch(q.prompt), isFalse, reason: q.prompt);
            expect(badOneCoeff.hasMatch(q.prompt), isFalse, reason: q.prompt);
            expect(badOneCoeff.hasMatch(q.hint), isFalse, reason: q.hint);
            for (final opt in q.options) {
              expect(badZeroX.hasMatch(opt), isFalse, reason: opt);
            }
          }
        }
      }
    },
  );

  test(
    'AdaptiveLearningService serializes concurrent recordAnswer calls and enforces streak rules',
    () async {
      await Future.wait([
        for (var i = 0; i < 5; i++)
          AdaptiveLearningService.recordAnswer(
            topicId: 'meet_algebra',
            isCorrect: true,
            usedHint: false,
          ),
      ]);

      final afterConcurrent =
          await AdaptiveLearningService.getProgress('meet_algebra');
      expect(afterConcurrent.totalAnswered, 5);
      expect(afterConcurrent.totalCorrect, 5);
      // 3 unhinted correct -> L2 (streak reset), +2 unhinted correct -> L2 (streak 2)
      expect(afterConcurrent.difficultyLevel, 2);
      expect(afterConcurrent.correctStreak, 2);

      // Hinted correct resets correctStreak without leveling up
      final afterHint = await AdaptiveLearningService.recordAnswer(
        topicId: 'meet_algebra',
        isCorrect: true,
        usedHint: true,
      );
      expect(afterHint.difficultyLevel, 2);
      expect(afterHint.correctStreak, 0);
      expect(afterHint.totalAnswered, 6);

      // Two wrong answers decrease difficulty back to L1
      await AdaptiveLearningService.recordAnswer(
        topicId: 'meet_algebra',
        isCorrect: false,
        usedHint: false,
      );
      final afterTwoWrong = await AdaptiveLearningService.recordAnswer(
        topicId: 'meet_algebra',
        isCorrect: false,
        usedHint: false,
      );
      expect(afterTwoWrong.difficultyLevel, 1);
      expect(afterTwoWrong.incorrectStreak, 0);
    },
  );

  test(
    'ChallengeSessionStore reload preserves newest lastPlayed timestamp',
    () async {
      final store = ChallengeSessionStore();
      const config = ChallengeConfig(
        mode: ChallengeMode.topicChallenge,
        form: SchoolForm.form1,
        topic: ChallengeTopic.meetAlgebra,
        questionCount: 5,
      );

      final older = DateTime(2026, 12, 1, 9, 0);
      final newer = DateTime(2026, 12, 10, 18, 30);

      store.recordResult(
        ChallengeResult(
          config: config,
          score: 3,
          totalQuestions: 5,
          bestStreak: 2,
          finalAdaptiveLevel: 1,
          elapsed: const Duration(seconds: 30),
          outcomes: const [],
          completedAt: older,
        ),
      );
      store.recordResult(
        ChallengeResult(
          config: config,
          score: 4,
          totalQuestions: 5,
          bestStreak: 3,
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 25),
          outcomes: const [],
          completedAt: newer,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final reloaded = ChallengeSessionStore();
      await reloaded.load();

      expect(
        reloaded.statsForMode(ChallengeMode.topicChallenge).lastPlayed,
        newer,
      );
      expect(
        reloaded
            .statsForTopic(SchoolForm.form1, ChallengeTopic.meetAlgebra)
            .lastPlayed,
        newer,
      );
    },
  );

  test(
    'ProfileStore.resetAllLearningProgress triggers one clean cloud sync',
    () async {
      final cloud = _CountingCloudRepo();
      SyncCoordinator.instance.configureForTesting(cloud);
      AuthStore.instance.configureForTesting(
        authService: _StubAuthService(
          const AuthUser(id: 'u_reset', email: 'reset@example.com'),
        ),
        syncCoordinator: SyncCoordinator.instance,
      );

      await ProgressService.saveExerciseResult(
        exerciseId: 'algebra_basics',
        score: 4,
        totalQuestions: 5,
      );
      await AdaptiveLearningService.recordAnswer(
        topicId: 'meet_algebra',
        isCorrect: true,
        usedHint: false,
      );
      ChallengeSessionStore.instance.recordResult(
        ChallengeResult(
          config: const ChallengeConfig(
            mode: ChallengeMode.quickPractice,
            form: SchoolForm.form1,
            questionCount: 5,
          ),
          score: 5,
          totalQuestions: 5,
          bestStreak: 5,
          finalAdaptiveLevel: 3,
          elapsed: const Duration(seconds: 20),
          outcomes: const [],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      cloud.upsertCalls = 0;

      await ProfileStore.instance.resetAllLearningProgress();
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(cloud.upsertCalls, 1);
      expect(cloud.lastUploaded, isNotNull);
      expect(cloud.lastUploaded!.exerciseProgress, isEmpty);
      expect(cloud.lastUploaded!.adaptiveProgress, isEmpty);
      expect(cloud.lastUploaded!.challengeSessions['totalSessionsCompleted'], 0);
    },
  );

  testWidgets(
    'ExerciseScreen handles empty questions and completes normal flow saving progress',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ExerciseScreen(
            title: 'Empty',
            topic: 'Algebra',
            exerciseId: 'empty_ex',
            topicId: 'meet_algebra',
            questions: [],
          ),
        ),
      );

      expect(find.text('No questions available'), findsOneWidget);
      expect(find.text('Back to Learning'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ExerciseScreen(
            title: 'Basics',
            topic: 'Meet Algebra',
            exerciseId: 'ex_one',
            topicId: 'meet_algebra',
            questions: [
              ExerciseQuestion(
                question: 'What is 1 + 1?',
                options: ['1', '2', '3', '4'],
                correctAnswer: 1,
                hint: 'Add one and one.',
                explanation: '1 + 1 = 2.',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.ensureVisible(find.text('View Results'));
      await tester.tap(find.text('View Results'));
      await tester.pumpAndSettle();

      final saved = await ProgressService.getExerciseProgress('ex_one');
      expect(saved, isNotNull);
      expect(saved!.latestScore, 1);
      expect(saved.totalQuestions, 1);
    },
  );

  testWidgets(
    'ChallengeSessionScreen handles 0s timer safely and preserves remaining time across toggle',
    (tester) async {
      final sampleBank = [
        const ChallengeQuestion(
          id: 'q1',
          form: SchoolForm.form1,
          topic: ChallengeTopic.meetAlgebra,
          difficulty: 1,
          prompt: 'Q1 prompt',
          options: ['1', '2', '3', '4'],
          correctIndex: 1,
          hint: 'Hint',
          explanation: 'Exp',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChallengeSessionScreen(
            config: const ChallengeConfig(
              mode: ChallengeMode.quickPractice,
              form: SchoolForm.form1,
              questionCount: 1,
              timerEnabled: true,
              secondsPerQuestion: 0,
            ),
            questionBank: sampleBank,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Time's up!"), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChallengeSessionScreen(
            key: const ValueKey('timer_5s'),
            config: const ChallengeConfig(
              mode: ChallengeMode.quickPractice,
              form: SchoolForm.form1,
              questionCount: 1,
              timerEnabled: true,
              secondsPerQuestion: 5,
            ),
            questionBank: sampleBank,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('0:05'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0:03'), findsOneWidget);

      await tester.tap(find.byTooltip('Turn timer off'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      await tester.tap(find.byTooltip('Turn timer on'));
      await tester.pump();
      expect(find.text('0:03'), findsOneWidget);
      expect(find.text('0:05'), findsNothing);
    },
  );

  testWidgets(
    'ProgressTab matches algebra_basics, avoids double-counting accuracy, and fits 360x640 with large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final exerciseMap = {
        'algebra_basics': ExerciseProgress(
          exerciseId: 'algebra_basics',
          latestScore: 4,
          bestScore: 4,
          totalQuestions: 5,
          attempts: 1,
          lastCompleted: DateTime(2026, 12, 15),
        ).toJson(),
      };
      final adaptiveMap = {
        'algebraic_terms': AdaptiveProgress(
          topicId: 'algebraic_terms',
          difficultyLevel: 2,
          totalCorrect: 1,
          totalAnswered: 2,
        ).toJson(),
      };
      SharedPreferences.setMockInitialValues({
        'guest_mathmash_exercise_progress': jsonEncode(exerciseMap),
        'guest_mathmash_adaptive_progress': jsonEncode(adaptiveMap),
      });

      final challengeStore = ChallengeSessionStore();
      challengeStore.recordResult(
        ChallengeResult(
          config: const ChallengeConfig(
            mode: ChallengeMode.topicChallenge,
            form: SchoolForm.form1,
            topic: ChallengeTopic.algebraicTerms,
            questionCount: 4,
          ),
          score: 4,
          totalQuestions: 4,
          bestStreak: 4,
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 20),
          outcomes: const [],
        ),
      );

      final profileStore = ProfileStore(
        initialProfile: const UserProfile(
          preferences: AppPreferences(largeTextEnabled: true),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.15),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: ProgressTab(
              challengeStore: challengeStore,
              profileStore: profileStore,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Meet Algebra'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      // Meet Algebra matches algebra_basics (80%)
      expect(find.text('Accuracy: 80%'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Algebraic Terms'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      // Algebraic Terms uses adaptive 1/2 = 50% without double-counting challenge 4/4 (which would be 5/6 = 83%)
      expect(find.text('Accuracy: 50%'), findsOneWidget);
      expect(find.text('Accuracy: 83%'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeScreen shows all 5 algebra topics including Simplifying at 360x640 with large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final profileStore = ProfileStore(
        initialProfile: const UserProfile(
          preferences: AppPreferences(largeTextEnabled: true),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.15),
            ),
            child: child!,
          ),
          home: HomeScreen(profileStore: profileStore),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Simplifying'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AlgebraIntroScreen progress bar stays below 100% on Knowledge Check Q1',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AlgebraIntroScreen(),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(find.text('Continue Learning'));
        await tester.tap(find.text('Continue Learning'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Start Knowledge Check'));
      await tester.tap(find.text('Start Knowledge Check'));
      await tester.pumpAndSettle();

      expect(find.text('Knowledge check'), findsOneWidget);
      final progressBar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progressBar.value, lessThan(1.0));
      expect(progressBar.value, closeTo(4 / 9, 0.001));
    },
  );
}
