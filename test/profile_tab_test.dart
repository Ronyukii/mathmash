import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/screens/auth/welcome_screen.dart';
import 'package:mathmash/screens/home/home_screen.dart';
import 'package:mathmash/screens/profile/profile_tab.dart';
import 'package:mathmash/screens/profile/settings_screen.dart';
import 'package:mathmash/services/challenge_session_store.dart';
import 'package:mathmash/services/profile_store.dart';
import 'package:mathmash/theme/app_theme.dart';
import 'package:mathmash/widgets/weekly_streak_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildProfileApp({
    required ProfileStore profileStore,
    required ChallengeSessionStore challengeStore,
    ProfileStatsLoader? statsLoader,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ProfileTab(
          profileStore: profileStore,
          challengeStore: challengeStore,
          statsLoader: statsLoader,
        ),
      ),
    );
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        250,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.physics is! NeverScrollableScrollPhysics,
            )
            .last,
      );
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('ProfileTab', () {
    testWidgets('renders default guest profile, rank, and locked badges',
        (tester) async {
      final profileStore = ProfileStore();
      final challengeStore = ChallengeSessionStore();

      await tester.pumpWidget(
        buildProfileApp(
          profileStore: profileStore,
          challengeStore: challengeStore,
          statsLoader: () async => const ProfileLearningStats(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Guest Learner'), findsOneWidget);
      expect(find.text('Form 1'), findsOneWidget);
      expect(find.text('Local Profile'), findsOneWidget);
      expect(find.text('LVL 1 • Beginner'), findsOneWidget);
      expect(find.text('0 / 6 unlocked'), findsOneWidget);
      expect(find.text('Daily goal'), findsOneWidget);
      expect(find.text('10 Qs'), findsOneWidget);
    });

    testWidgets('reflects live exercise and challenge stats in rank and badges',
        (tester) async {
      final profileStore = ProfileStore();
      final challengeStore = ChallengeSessionStore();
      challengeStore.recordResult(
        ChallengeResult(
          config: const ChallengeConfig(
            mode: ChallengeMode.quickPractice,
            form: SchoolForm.form1,
            questionCount: 5,
          ),
          score: 5,
          totalQuestions: 5,
          bestStreak: 4,
          finalAdaptiveLevel: 2,
          elapsed: const Duration(seconds: 25),
          outcomes: const [],
        ),
      );

      await tester.pumpWidget(
        buildProfileApp(
          profileStore: profileStore,
          challengeStore: challengeStore,
          statsLoader: () async => const ProfileLearningStats(
            exercisesCompleted: 2,
            averageAccuracyPercent: 90,
            highestAdaptiveLevel: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 2 exercises + 1 challenge = 3 activities => LVL 3 Intermediate
      expect(find.text('LVL 3 • Intermediate'), findsOneWidget);
      // 5 of 6 badges unlocked (all except Math Regular which requires 5).
      expect(find.text('5 / 6 unlocked'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('Level 2'), findsOneWidget);
    });

    testWidgets('editing profile updates name, Form, avatar, and daily goal',
        (tester) async {
      final profileStore = ProfileStore();
      final challengeStore = ChallengeSessionStore();

      await tester.pumpWidget(
        buildProfileApp(
          profileStore: profileStore,
          challengeStore: challengeStore,
          statsLoader: () async => const ProfileLearningStats(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile_hero_edit_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('edit_profile_name_field')),
        'Aisyah',
      );
      await tapVisible(tester, find.byKey(const Key('avatar_choice_rocket')));
      await tapVisible(tester, find.text('Form 2'));
      await tapVisible(tester, find.text('15 Qs'));
      await tapVisible(
        tester,
        find.byKey(const Key('edit_profile_save_button')),
      );

      expect(profileStore.profile.displayName, 'Aisyah');
      expect(profileStore.profile.avatarId, 'rocket');
      expect(profileStore.profile.schoolForm, SchoolForm.form2);
      expect(profileStore.profile.dailyGoal, 15);
      expect(find.text('Aisyah'), findsOneWidget);
      expect(find.text('Form 2'), findsOneWidget);
      expect(find.text('15 Qs'), findsOneWidget);
    });

    testWidgets(
        'Settings screen updates preferences and resets learning progress',
        (tester) async {
      final profileStore = ProfileStore();
      final challengeStore = ChallengeSessionStore();
      challengeStore.recordResult(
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
          elapsed: const Duration(seconds: 20),
          outcomes: const [],
        ),
      );

      await tester.pumpWidget(
        buildProfileApp(
          profileStore: profileStore,
          challengeStore: challengeStore,
          statsLoader: () async => const ProfileLearningStats(),
        ),
      );
      await tester.pumpAndSettle();

      await tapVisible(tester, find.byKey(const Key('profile_settings_tile')));
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('settings_timer_switch')));
      expect(profileStore.profile.preferences.defaultTimerEnabled, isTrue);

      await tapVisible(
        tester,
        find.byKey(const Key('settings_large_text_switch')),
      );
      expect(profileStore.profile.preferences.largeTextEnabled, isTrue);

      await tapVisible(
        tester,
        find.byKey(const Key('settings_reset_progress_tile')),
      );
      expect(find.text('Reset learning progress?'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(challengeStore.totalSessionsCompleted, 0);
      expect(find.text('Learning progress has been reset.'), findsOneWidget);
    });

    testWidgets(
      'Log Off returns to WelcomeScreen while keeping local profile saved',
      (tester) async {
        final profileStore = ProfileStore();
        await profileStore.updateProfile(
          displayName: 'Ikhwan',
          schoolForm: SchoolForm.form2,
        );
        final challengeStore = ChallengeSessionStore();

        await tester.pumpWidget(
          buildProfileApp(
            profileStore: profileStore,
            challengeStore: challengeStore,
            statsLoader: () async => const ProfileLearningStats(),
          ),
        );
        await tester.pumpAndSettle();

        // Cancel keeps user on ProfileTab.
        await tapVisible(tester, find.byKey(const Key('profile_log_off_button')));
        expect(find.text('Log off MathMash?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileTab), findsOneWidget);

        // Confirm navigates to WelcomeScreen and preserves saved profile.
        await tapVisible(tester, find.byKey(const Key('profile_log_off_button')));
        await tester.tap(find.byKey(const Key('confirm_log_off_button')));
        await tester.pumpAndSettle();

        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(profileStore.profile.displayName, 'Ikhwan');
        expect(profileStore.profile.schoolForm, SchoolForm.form2);
      },
    );
  });

  group('HomeScreen integration', () {
    testWidgets(
      'Profile edits update Home greeting and Profile tab renders cleanly at 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final profileStore = ProfileStore();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: HomeScreen(profileStore: profileStore),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('HELLO, LEARNER!'), findsOneWidget);

        // Navigate to Profile tab and edit display name + Form.
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileTab), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('profile_hero_edit_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('edit_profile_name_field')),
          'Ikhwan',
        );
        await tapVisible(tester, find.text('Form 2'));
        await tapVisible(
          tester,
          find.byKey(const Key('edit_profile_save_button')),
        );

        // Return to Home tab and verify greeting updated live.
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();

        expect(find.text('HELLO, IKHWAN!'), findsOneWidget);
        expect(
          find.text('Form 2 • Small steps make big discoveries.'),
          findsOneWidget,
        );
        expect(find.byType(WeeklyStreakCard), findsOneWidget);
        expect(find.text('Weekly Streak'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('WeeklyStreakCard computes and renders active study streak days',
        (tester) async {
      final wednesday = DateTime(2026, 12, 16); // Wednesday
      final dates = {
        DateTime(2026, 12, 14), // Mon
        DateTime(2026, 12, 15), // Tue
        DateTime(2026, 12, 16), // Wed (today)
      };

      expect(computeDayStreak(dates, now: wednesday), 3);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: WeeklyStreakCard(
                now: wednesday,
                activeDatesOverride: dates,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Weekly Streak'), findsOneWidget);
      expect(find.text('3 days'), findsOneWidget);
      expect(find.text('Today done • 3/7 days this week'), findsOneWidget);
      expect(find.text('Mo'), findsOneWidget);
      expect(find.text('Su'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
