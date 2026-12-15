import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/adaptive_progress.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/models/exercise_progress.dart';
import 'package:mathmash/models/user_profile.dart';
import 'package:mathmash/screens/auth/sign_in_screen.dart';
import 'package:mathmash/screens/auth/welcome_screen.dart';
import 'package:mathmash/screens/profile/profile_tab.dart';
import 'package:mathmash/services/adaptive_learning_service.dart';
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

class _FakeAuthService implements AuthService {
  _FakeAuthService({AuthUser? initialUser}) : _current = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      id: 'uid_${email.split('@').first}',
      email: email,
      displayName: email.split('@').first,
    );
    _current = user;
    _controller.add(user);
    return AuthResult.ok(user);
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      id: 'uid_${email.split('@').first}',
      email: email,
      displayName: displayName,
    );
    _current = user;
    _controller.add(user);
    return AuthResult.ok(user);
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }
}

class _FakeCloudProgressRepository implements CloudProgressRepository {
  final Map<String, CloudUserProgress> rows = <String, CloudUserProgress>{};
  int fetchCalls = 0;
  int upsertCalls = 0;
  bool isAvailableValue = true;

  @override
  bool get isAvailable => isAvailableValue;

  @override
  Future<CloudUserProgress?> fetchUserProgress(String userId) async {
    fetchCalls++;
    return rows[userId];
  }

  @override
  Future<void> upsertUserProgress(CloudUserProgress progress) async {
    upsertCalls++;
    rows[progress.userId] = progress;
  }
}

void main() {
  late _FakeAuthService fakeAuth;
  late _FakeCloudProgressRepository fakeCloud;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    StorageScope.setGuest();
    fakeAuth = _FakeAuthService();
    fakeCloud = _FakeCloudProgressRepository();
    SyncCoordinator.instance.configureForTesting(fakeCloud);
    AuthStore.instance.configureForTesting(
      authService: fakeAuth,
      syncCoordinator: SyncCoordinator.instance,
    );
    await ProfileStore.instance.resetProfileToDefaults();
    ChallengeSessionStore.instance.reset();
  });

  tearDown(() async {
    if (AuthStore.instance.isAuthenticated) {
      await AuthStore.instance.signOut();
    }
    StorageScope.setGuest();
  });

  group('Guest vs per-user cloud storage isolation', () {
    test('guest mode writes only guest_* keys and never calls Supabase', () async {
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
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 20),
          outcomes: const [],
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(StorageScope.isGuest, isTrue);
      expect(fakeCloud.fetchCalls, 0);
      expect(fakeCloud.upsertCalls, 0);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('guest_mathmash_exercise_progress'), isNotNull);
      expect(prefs.getString('guest_mathmash_adaptive_progress'), isNotNull);
      expect(prefs.getString('guest_mathmash_challenge_sessions_v1'), isNotNull);
    });

    test('new account sign-up syncs current Guest progression into cloud and user_<uid>_* cache', () async {
      await ProgressService.saveExerciseResult(
        exerciseId: 'algebra_basics',
        score: 5,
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
            form: SchoolForm.form2,
            questionCount: 5,
          ),
          score: 4,
          totalQuestions: 5,
          bestStreak: 3,
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 25),
          outcomes: const [],
        ),
      );
      await ProfileStore.instance.updateProfile(
        displayName: 'Guest Hero',
        schoolForm: SchoolForm.form2,
      );

      final signedUp = await AuthStore.instance.signUp(
        displayName: 'Aina',
        email: 'aina@school.my',
        password: 'password123',
      );
      expect(signedUp, isTrue);
      expect(AuthStore.instance.isAuthenticated, isTrue);
      expect(StorageScope.prefix, 'user_uid_aina');

      // New account inherits local Guest progression and uploads it to Supabase.
      expect(await ProgressService.getCompletedExerciseCount(), 1);
      expect(await AdaptiveLearningService.getAllProgress(), isNotEmpty);
      expect(ChallengeSessionStore.instance.totalSessionsCompleted, 1);
      expect(ProfileStore.instance.profile.displayName, 'Aina');
      expect(ProfileStore.instance.profile.schoolForm, SchoolForm.form2);

      final cloudRow = fakeCloud.rows['uid_aina'];
      expect(cloudRow, isNotNull);
      expect(cloudRow!.exerciseProgress.containsKey('algebra_basics'), isTrue);
      expect(cloudRow.adaptiveProgress.containsKey('meet_algebra'), isTrue);
      expect(cloudRow.challengeSessions['totalSessionsCompleted'], 1);
      expect(cloudRow.profile.schoolForm, SchoolForm.form2);
      expect(cloudRow.displayName, 'Aina');

      // Subsequent progress while signed in stays isolated from guest_*.
      await ProgressService.saveExerciseResult(
        exerciseId: 'linear_equations_exercise',
        score: 4,
        totalQuestions: 5,
      );
      await Future<void>.delayed(Duration.zero);
      expect(await ProgressService.getCompletedExerciseCount(), 2);

      // Signing out restores original Guest progress without account-only additions.
      await AuthStore.instance.signOut();
      expect(StorageScope.isGuest, isTrue);
      expect(await ProgressService.getCompletedExerciseCount(), 1);
      expect(ProfileStore.instance.profile.displayName, 'Guest Hero');
    });

    test('multiple accounts on same device isolate user_<uid>_* caches and sync back to cloud', () async {
      fakeCloud.rows['uid_ali'] = CloudUserProgress(
        userId: 'uid_ali',
        displayName: 'Ali',
        email: 'ali@school.my',
        profile: const UserProfile(
          displayName: 'Ali',
          schoolForm: SchoolForm.form2,
        ),
        exerciseProgress: {
          'algebra_basics': ExerciseProgress(
            exerciseId: 'algebra_basics',
            latestScore: 4,
            bestScore: 5,
            totalQuestions: 5,
            attempts: 2,
            lastCompleted: DateTime(2026, 12, 10),
          ),
        },
        adaptiveProgress: const {
          'linear_equations': AdaptiveProgress(
            topicId: 'linear_equations',
            difficultyLevel: 2,
            totalCorrect: 6,
            totalAnswered: 8,
          ),
        },
        challengeSessions: const <String, dynamic>{},
        updatedAt: DateTime(2026, 12, 10),
      );

      await AuthStore.instance.signIn(
        email: 'ali@school.my',
        password: 'password123',
      );
      expect(ProfileStore.instance.profile.displayName, 'Ali');
      expect(ProfileStore.instance.profile.schoolForm, SchoolForm.form2);
      expect(await ProgressService.getCompletedExerciseCount(), 1);
      expect(await AdaptiveLearningService.getDifficultyLevel('linear_equations'), 2);

      // Save new exercise while signed in as Ali -> syncs to Ali's cloud row.
      final upsertsBefore = fakeCloud.upsertCalls;
      await ProgressService.saveExerciseResult(
        exerciseId: 'linear_equations_exercise',
        score: 3,
        totalQuestions: 5,
      );
      await Future<void>.delayed(Duration.zero);
      expect(fakeCloud.upsertCalls, greaterThan(upsertsBefore));
      expect(
        fakeCloud.rows['uid_ali']!.exerciseProgress.containsKey(
          'linear_equations_exercise',
        ),
        isTrue,
      );

      // Switch to second account (Siti) -> isolated cache and fresh cloud row.
      await AuthStore.instance.signOut();
      await AuthStore.instance.signUp(
        displayName: 'Siti',
        email: 'siti@school.my',
        password: 'password123',
      );
      expect(StorageScope.prefix, 'user_uid_siti');
      expect(await ProgressService.getCompletedExerciseCount(), 0);
      expect(ProfileStore.instance.profile.displayName, 'Siti');
      expect(ProfileStore.instance.profile.schoolForm, SchoolForm.form1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_uid_ali_mathmash_exercise_progress'), isNotNull);
      expect(prefs.getString('user_uid_siti_mathmash_exercise_progress'), isNotNull);
    });

    test('signIn moves local Guest progress into an empty cloud account automatically', () async {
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
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 35),
          outcomes: const [],
          completedAt: DateTime(2026, 12, 12, 10),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      // Existing account whose cloud row is present but completely empty.
      fakeCloud.rows['uid_hana'] = CloudUserProgress.freshDefault(
        userId: 'uid_hana',
        displayName: 'Hana',
        email: 'hana@school.my',
      );

      final signedIn = await AuthStore.instance.signIn(
        email: 'hana@school.my',
        password: 'password123',
      );
      expect(signedIn, isTrue);
      expect(StorageScope.prefix, 'user_uid_hana');
      expect(await ProgressService.getCompletedExerciseCount(), 1);
      expect(await AdaptiveLearningService.getDifficultyLevel('meet_algebra'), 1);
      final adaptiveHana =
          await AdaptiveLearningService.getProgress('meet_algebra');
      expect(adaptiveHana.totalAnswered, 1);
      expect(ChallengeSessionStore.instance.totalSessionsCompleted, 1);

      final cloudRow = fakeCloud.rows['uid_hana'];
      expect(cloudRow, isNotNull);
      expect(cloudRow!.exerciseProgress.containsKey('algebra_basics'), isTrue);
      expect(cloudRow.adaptiveProgress.containsKey('meet_algebra'), isTrue);
      expect(cloudRow.challengeSessions['totalSessionsCompleted'], 1);
    });

    test('manual sync merges local Guest progress into a populated account without overwriting cloud data', () async {
      await ProgressService.saveExerciseResult(
        exerciseId: 'guest_only_exercise',
        score: 5,
        totalQuestions: 5,
      );
      await AdaptiveLearningService.recordAnswer(
        topicId: 'algebraic_terms',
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
          score: 4,
          totalQuestions: 5,
          bestStreak: 3,
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 40),
          outcomes: const [],
          completedAt: DateTime(2026, 12, 11, 9),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      fakeCloud.rows['uid_ali'] = CloudUserProgress(
        userId: 'uid_ali',
        displayName: 'Ali',
        email: 'ali@school.my',
        profile: const UserProfile(
          displayName: 'Ali',
          schoolForm: SchoolForm.form2,
        ),
        exerciseProgress: {
          'algebra_basics': ExerciseProgress(
            exerciseId: 'algebra_basics',
            latestScore: 4,
            bestScore: 5,
            totalQuestions: 5,
            attempts: 2,
            lastCompleted: DateTime(2026, 12, 10),
          ),
        },
        adaptiveProgress: const {
          'linear_equations': AdaptiveProgress(
            topicId: 'linear_equations',
            difficultyLevel: 2,
            totalCorrect: 6,
            totalAnswered: 8,
          ),
        },
        challengeSessions: const <String, dynamic>{},
        updatedAt: DateTime(2026, 12, 10),
      );

      await AuthStore.instance.signIn(
        email: 'ali@school.my',
        password: 'password123',
      );
      // Initial sign-in preserves populated cloud state before manual merge.
      expect(await ProgressService.getCompletedExerciseCount(), 1);
      expect(
        await ProgressService.getExerciseProgress('guest_only_exercise'),
        isNull,
      );

      // Manual sync merges local Guest progress into Ali's account & cloud.
      final synced = await SyncCoordinator.instance.syncCurrentUserProgress(
        email: 'ali@school.my',
        includeLocalGuestData: true,
      );
      expect(synced, isTrue);
      expect(await ProgressService.getCompletedExerciseCount(), 2);
      expect(
        await ProgressService.getExerciseProgress('guest_only_exercise'),
        isNotNull,
      );
      expect(
        (await AdaptiveLearningService.getProgress('algebraic_terms'))
            .totalAnswered,
        1,
      );
      expect(
        (await AdaptiveLearningService.getProgress('linear_equations'))
            .totalAnswered,
        8,
      );
      expect(ChallengeSessionStore.instance.totalSessionsCompleted, 1);

      final cloudRow = fakeCloud.rows['uid_ali']!;
      expect(cloudRow.exerciseProgress.length, 2);
      expect(cloudRow.adaptiveProgress.containsKey('algebraic_terms'), isTrue);
      expect(cloudRow.adaptiveProgress.containsKey('linear_equations'), isTrue);
      expect(cloudRow.challengeSessions['totalSessionsCompleted'], 1);

      // Repeating manual sync is idempotent (no duplicated attempts/sessions).
      final syncedAgain =
          await SyncCoordinator.instance.syncCurrentUserProgress(
        email: 'ali@school.my',
        includeLocalGuestData: true,
      );
      expect(syncedAgain, isTrue);
      expect(ChallengeSessionStore.instance.totalSessionsCompleted, 1);
      expect(
        (await ProgressService.getExerciseProgress('guest_only_exercise'))!
            .attempts,
        1,
      );
    });

    test('manual sync reports clear diagnostic when cloud backend is unavailable while still saving merged local data', () async {
      await ProgressService.saveExerciseResult(
        exerciseId: 'guest_offline_test',
        score: 3,
        totalQuestions: 5,
      );

      fakeCloud.rows['uid_zara'] = CloudUserProgress(
        userId: 'uid_zara',
        displayName: 'Zara',
        email: 'zara@school.my',
        profile: const UserProfile(displayName: 'Zara'),
        exerciseProgress: {
          'algebra_basics': ExerciseProgress(
            exerciseId: 'algebra_basics',
            latestScore: 5,
            bestScore: 5,
            totalQuestions: 5,
            attempts: 1,
            lastCompleted: DateTime(2026, 12, 10),
          ),
        },
        adaptiveProgress: const <String, AdaptiveProgress>{},
        challengeSessions: const <String, dynamic>{},
        updatedAt: DateTime(2026, 12, 10),
      );

      await AuthStore.instance.signIn(
        email: 'zara@school.my',
        password: 'password123',
      );
      fakeCloud.isAvailableValue = false;

      final ok = await SyncCoordinator.instance.syncCurrentUserProgress(
        email: 'zara@school.my',
        includeLocalGuestData: true,
      );
      expect(ok, isFalse);
      expect(SyncCoordinator.instance.lastError, isNotNull);
      expect(
        await ProgressService.getExerciseProgress('guest_offline_test'),
        isNotNull,
      );
    });
  });

  group('ProfileTab auth state rendering', () {
    testWidgets(
      'shows Guest Learner, Local Profile, and Sign In / Create Account in guest mode, and Cloud Synced credentials when signed in',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              appBar: AppBar(title: const Text('Profile')),
              body: ProfileTab(
                authStore: AuthStore.instance,
                profileStore: ProfileStore.instance,
                challengeStore: ChallengeSessionStore.instance,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Guest Learner'), findsOneWidget);
        expect(find.text('Local Profile'), findsOneWidget);
        expect(find.text('Cloud Synced'), findsNothing);

        final mainScrollable = find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.physics is! NeverScrollableScrollPhysics,
            )
            .last;

        final signInFinder = find.byKey(const Key('profile_sign_in_tile'));
        await tester.scrollUntilVisible(
          signInFinder,
          250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Sign In / Create Account'), findsOneWidget);

        final directSignInFinder =
            find.byKey(const Key('profile_direct_sign_in_button'));
        await tester.scrollUntilVisible(
          directSignInFinder,
          250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();
        expect(directSignInFinder, findsOneWidget);
        expect(find.byKey(const Key('profile_log_off_button')), findsOneWidget);
        expect(
          tester.getTopLeft(directSignInFinder).dy,
          lessThan(
            tester
                .getTopLeft(find.byKey(const Key('profile_log_off_button')))
                .dy,
          ),
        );

        // Tapping direct Sign In opens SignInScreen immediately without logging off first.
        await tester.tap(directSignInFinder);
        await tester.pumpAndSettle();
        expect(find.byType(SignInScreen), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // Sign in -> ProfileTab updates reactively via AuthStore listener.
        await AuthStore.instance.signUp(
          displayName: 'Nurul',
          email: 'nurul@school.my',
          password: 'password123',
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Nurul'),
          -250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();

        expect(find.text('Nurul'), findsOneWidget);
        expect(find.text('nurul@school.my'), findsOneWidget);
        expect(find.text('Cloud Synced'), findsOneWidget);
        expect(find.text('Sign In / Create Account'), findsNothing);
        expect(find.byKey(const Key('profile_direct_sign_in_button')), findsNothing);

        // Simulate local Guest exercise data present on device while signed in.
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'guest_mathmash_exercise_progress',
          '{"guest_profile_sync":{"exerciseId":"guest_profile_sync","latestScore":4,"bestScore":4,"totalQuestions":5,"attempts":1,"lastCompleted":"2026-12-12T08:00:00.000"}}',
        );

        // Verify manual cloud sync button merges local Guest data and uploads to cloud.
        final syncNowFinder = find.byKey(const Key('profile_sync_now_tile'));
        await tester.scrollUntilVisible(
          syncNowFinder,
          250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Sync Progress Now'), findsOneWidget);

        final upsertsBeforeManualSync = fakeCloud.upsertCalls;
        await tester.tap(syncNowFinder);
        await tester.pumpAndSettle();
        expect(fakeCloud.upsertCalls, greaterThan(upsertsBeforeManualSync));
        expect(
          fakeCloud.rows['uid_nurul']!.exerciseProgress
              .containsKey('guest_profile_sync'),
          isTrue,
        );
        expect(
          find.text('Local progress synced to your account and cloud.'),
          findsOneWidget,
        );

        final signOutFinder = find.byKey(const Key('profile_sign_out_button'));
        await tester.scrollUntilVisible(
          signOutFinder,
          250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Sign Out / Switch Account'), findsOneWidget);

        await tester.tap(signOutFinder);
        await tester.pumpAndSettle();
        expect(find.text('Sign out & switch account?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('confirm_sign_out_button')));
        await tester.pumpAndSettle();

        expect(AuthStore.instance.isGuest, isTrue);
        expect(StorageScope.isGuest, isTrue);
        expect(find.byType(WelcomeScreen), findsOneWidget);
      },
    );
  });
}
