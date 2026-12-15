import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/models/user_profile.dart';
import 'package:mathmash/services/adaptive_learning_service.dart';
import 'package:mathmash/services/challenge_session_store.dart';
import 'package:mathmash/services/profile_store.dart';
import 'package:mathmash/services/progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UserProfile model', () {
    test('provides expected defaults and greetingName behavior', () {
      const guest = UserProfile();
      expect(guest.displayName, 'Guest Learner');
      expect(guest.isDefaultName, isTrue);
      expect(guest.greetingName, 'LEARNER');
      expect(guest.schoolForm, SchoolForm.form1);
      expect(guest.dailyGoal, 10);
      expect(guest.avatar.id, 'student');
      expect(guest.preferences.defaultTimerEnabled, isFalse);
      expect(guest.preferences.defaultSecondsPerQuestion, 45);
      expect(guest.preferences.largeTextEnabled, isFalse);

      final custom = guest.copyWith(displayName: '  Aisyah  ');
      expect(custom.isDefaultName, isFalse);
      expect(custom.greetingName, 'AISYAH');
    });

    test('round-trips toJson and fromJson safely', () {
      const original = UserProfile(
        displayName: 'Haziq',
        schoolForm: SchoolForm.form2,
        avatarId: 'rocket',
        dailyGoal: 15,
        preferences: AppPreferences(
          defaultTimerEnabled: true,
          defaultSecondsPerQuestion: 30,
          largeTextEnabled: true,
        ),
      );

      final restored = UserProfile.fromJson(original.toJson());
      expect(restored, original);
    });

    test('falls back safely on invalid json values', () {
      final restored = UserProfile.fromJson({
        'displayName': '   ',
        'schoolForm': 99,
        'avatarId': 'unknown_icon',
        'dailyGoal': 2,
        'preferences': {
          'defaultTimerEnabled': true,
          'defaultSecondsPerQuestion': 999,
          'largeTextEnabled': false,
        },
      });

      expect(restored.displayName, UserProfile.defaultDisplayName);
      expect(restored.schoolForm, SchoolForm.form1);
      expect(restored.avatarId, 'student');
      expect(restored.dailyGoal, 5);
      expect(restored.preferences.defaultSecondsPerQuestion, 45);
    });
  });

  group('LearnerRank and LearnerBadge', () {
    test('computes rank levels from total activity count', () {
      expect(LearnerRank.fromActivityCount(0).level, 1);
      expect(LearnerRank.fromActivityCount(0).title, 'Beginner');
      expect(LearnerRank.fromActivityCount(1).level, 2);
      expect(LearnerRank.fromActivityCount(1).title, 'Standard Student');
      expect(LearnerRank.fromActivityCount(3).level, 3);
      expect(LearnerRank.fromActivityCount(3).title, 'Intermediate');
      expect(LearnerRank.fromActivityCount(6).level, 4);
      expect(LearnerRank.fromActivityCount(6).title, 'Advanced');
      expect(LearnerRank.fromActivityCount(10).level, 5);
      expect(LearnerRank.fromActivityCount(10).title, 'Expert');
      expect(LearnerRank.fromActivityCount(10).progressFor(10), 1.0);
    });

    test('evaluates badge unlocks accurately', () {
      final locked = LearnerBadge.evaluate(
        exercisesCompleted: 0,
        challengesCompleted: 0,
        bestStreak: 0,
        averageAccuracyPercent: 0,
        highestAdaptiveLevel: 1,
      );
      expect(locked.where((b) => b.unlocked), isEmpty);

      final unlocked = LearnerBadge.evaluate(
        exercisesCompleted: 3,
        challengesCompleted: 2,
        bestStreak: 4,
        averageAccuracyPercent: 85,
        highestAdaptiveLevel: 2,
      );
      expect(unlocked.every((b) => b.unlocked), isTrue);
    });
  });

  group('ProfileStore persistence', () {
    test('saves and reloads profile and preferences via SharedPreferences',
        () async {
      final store = ProfileStore();
      await store.load();
      expect(store.isLoaded, isTrue);

      await store.updateProfile(
        displayName: 'Danial',
        schoolForm: SchoolForm.form3,
        avatarId: 'bulb',
        dailyGoal: 20,
      );
      await store.updatePreferences(
        defaultTimerEnabled: true,
        defaultSecondsPerQuestion: 60,
        largeTextEnabled: true,
      );

      final reloaded = ProfileStore();
      await reloaded.load();
      expect(reloaded.profile.displayName, 'Danial');
      expect(reloaded.profile.schoolForm, SchoolForm.form3);
      expect(reloaded.profile.avatarId, 'bulb');
      expect(reloaded.profile.dailyGoal, 20);
      expect(reloaded.profile.preferences.defaultTimerEnabled, isTrue);
      expect(reloaded.profile.preferences.defaultSecondsPerQuestion, 60);
      expect(reloaded.profile.preferences.largeTextEnabled, isTrue);
    });

    test('blank displayName reverts to Guest Learner', () async {
      final store = ProfileStore();
      await store.updateProfile(displayName: 'Aina');
      expect(store.profile.displayName, 'Aina');

      await store.updateProfile(displayName: '   ');
      expect(store.profile.displayName, UserProfile.defaultDisplayName);
    });

    test('resetAllLearningProgress clears exercises, adaptive, and challenges',
        () async {
      final profileStore = ProfileStore();
      final challengeStore = ChallengeSessionStore();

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
      challengeStore.recordResult(
        ChallengeResult(
          config: const ChallengeConfig(
            mode: ChallengeMode.quickPractice,
            form: SchoolForm.form1,
            questionCount: 5,
          ),
          score: 5,
          totalQuestions: 5,
          bestStreak: 5,
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 30),
          outcomes: const [],
        ),
      );

      expect(await ProgressService.getCompletedExerciseCount(), 1);
      expect((await AdaptiveLearningService.getAllProgress()).length, 1);
      expect(challengeStore.totalSessionsCompleted, 1);

      await profileStore.resetAllLearningProgress(
        challengeStore: challengeStore,
      );

      expect(await ProgressService.getCompletedExerciseCount(), 0);
      expect(await AdaptiveLearningService.getAllProgress(), isEmpty);
      expect(challengeStore.totalSessionsCompleted, 0);
    });

    test('resetProfileToDefaults restores default profile and clears storage',
        () async {
      final store = ProfileStore();
      await store.updateProfile(
        displayName: 'Farah',
        schoolForm: SchoolForm.form2,
        avatarId: 'star',
        dailyGoal: 15,
      );

      await store.resetProfileToDefaults();
      expect(store.profile, const UserProfile());

      final reloaded = ProfileStore();
      await reloaded.load();
      expect(reloaded.profile, const UserProfile());
    });
  });
}
