import 'dart:ui' show Tristate;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/data/challenges/challenge_question_bank.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/screens/challenges/challenge_session_screen.dart';
import 'package:mathmash/screens/challenges/challenge_setup_sheet.dart';
import 'package:mathmash/screens/challenges/challenges_tab.dart';
import 'package:mathmash/screens/home/home_screen.dart';
import 'package:mathmash/services/challenge_session_store.dart';
import 'package:mathmash/theme/app_theme.dart';

Widget _buildTabApp({
  required ChallengeSessionStore store,
  List<ChallengeQuestion>? questionBank,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      appBar: AppBar(title: const Text('Challenges')),
      body: ChallengesTab(
        store: store,
        questionBank: questionBank,
      ),
    ),
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('challenge_question_bank', () {
    test('combines all 225 questions and filters by form and topic', () {
      expect(allChallengeQuestions.length, 225);
      for (final form in SchoolForm.values) {
        final byForm = questionsForForm(form);
        expect(byForm.length, 75);
        expect(byForm.every((q) => q.form == form), isTrue);

        for (final topic in ChallengeTopic.values) {
          final byTopic = questionsFor(form, topic);
          expect(byTopic.length, 15);
          expect(
            byTopic.every((q) => q.form == form && q.topic == topic),
            isTrue,
          );
        }
      }
    });
  });

  group('ChallengesTab', () {
    testWidgets('renders banner, Form 1 default selector, and all 3 cards',
        (tester) async {
      final store = ChallengeSessionStore();

      await tester.pumpWidget(_buildTabApp(store: store));

      expect(find.text('Ready for a challenge?'), findsOneWidget);
      expect(find.text('Form 1'), findsOneWidget);
      expect(find.text('Form 2'), findsOneWidget);
      expect(find.text('Form 3'), findsOneWidget);

      // Form 1 is selected by default via Semantics.
      final form1Semantics = tester.getSemantics(
        find.ancestor(
          of: find.text('Form 1'),
          matching: find.byType(Semantics),
        ).first,
      );
      final form2Semantics = tester.getSemantics(
        find.ancestor(
          of: find.text('Form 2'),
          matching: find.byType(Semantics),
        ).first,
      );
      expect(
        form1Semantics.flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(
        form2Semantics.flagsCollection.isSelected,
        Tristate.isFalse,
      );

      // Session summary bar is hidden before any session completes.
      expect(find.textContaining('Sessions:'), findsNothing);

      // All 3 challenge cards and their default tags render.
      expect(find.text('Quick practice'), findsOneWidget);
      expect(find.text('5 questions • Adaptive'), findsOneWidget);
      expect(find.text('Ready to play'), findsOneWidget);

      expect(find.text('Topic challenge'), findsOneWidget);
      expect(find.text('15 questions • Scales up'), findsOneWidget);
      expect(find.text('Choose a topic'), findsOneWidget);

      expect(find.text('Mixed challenge'), findsOneWidget);
      expect(find.text('20 questions • Mixed topics'), findsOneWidget);
      expect(find.text('Varied difficulty'), findsOneWidget);
    });

    testWidgets(
      'switching Form 1 -> Form 2 updates displayed status tags cleanly',
      (tester) async {
        final store = ChallengeSessionStore();
        store.recordResult(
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
            elapsed: const Duration(seconds: 30),
            outcomes: const [],
          ),
        );

        await tester.pumpWidget(_buildTabApp(store: store));

        // On Form 1, Quick practice shows its best score tag.
        expect(find.text('Best: 4/5 (80%)'), findsOneWidget);
        expect(find.text('Ready to play'), findsNothing);
        expect(find.text('Sessions: 1'), findsOneWidget);
        expect(find.text('Best streak: 3'), findsOneWidget);

        // Switch to Form 2 -> Quick practice returns to unplayed tag for Form 2.
        await tester.tap(find.text('Form 2'));
        await tester.pumpAndSettle();

        expect(find.text('Best: 4/5 (80%)'), findsNothing);
        expect(find.text('Ready to play'), findsOneWidget);
        expect(find.text('Choose a topic'), findsOneWidget);
        expect(find.text('Varied difficulty'), findsOneWidget);

        // Switch back to Form 1 -> Form 1 best score tag reappears.
        await tester.tap(find.text('Form 1'));
        await tester.pumpAndSettle();

        expect(find.text('Best: 4/5 (80%)'), findsOneWidget);
        expect(find.text('Ready to play'), findsNothing);
      },
    );

    testWidgets(
      'tapping Quick practice launches ChallengeSessionScreen immediately without setup sheet and updates best score on completion',
      (tester) async {
        final store = ChallengeSessionStore();

        await tester.pumpWidget(_buildTabApp(store: store));

        await _tapVisible(tester, find.text('Quick practice'));

        // Setup sheet must NOT appear; ChallengeSessionScreen opens immediately.
        expect(find.byType(ChallengeSetupSheet), findsNothing);
        expect(find.byType(ChallengeSessionScreen), findsOneWidget);
        expect(find.text('Question 1 of 5'), findsOneWidget);

        // Complete all 5 questions by tapping option A on each question.
        for (var i = 0; i < 5; i++) {
          await _tapVisible(tester, find.text('A'));
          final buttonFinder =
              find.text(i < 4 ? 'Next Question' : 'View Results');
          await _tapVisible(tester, buttonFinder);
        }

        // Result view is visible; return to Challenges tab.
        expect(find.text('CHALLENGE COMPLETE'), findsOneWidget);
        await _tapVisible(tester, find.text('Back to Challenges'));

        expect(find.byType(ChallengeSessionScreen), findsNothing);
        expect(find.byType(ChallengesTab), findsOneWidget);

        // Best score tag & session summary bar updated immediately.
        expect(find.text('Sessions: 1'), findsOneWidget);
        expect(find.textContaining('Best streak:'), findsOneWidget);
        expect(find.text('Ready to play'), findsNothing);
        expect(find.textContaining('Best: '), findsOneWidget);
        expect(
          store.statsForMode(
            ChallengeMode.quickPractice,
            form: SchoolForm.form1,
          ).hasPlayed,
          isTrue,
        );
      },
    );

    testWidgets(
      'tapping Topic challenge opens setup sheet (default 15 questions) and starting launches ChallengeSessionScreen with 15 questions',
      (tester) async {
        final store = ChallengeSessionStore();

        await tester.pumpWidget(_buildTabApp(store: store));

        await _tapVisible(tester, find.text('Topic challenge'));

        expect(find.byType(ChallengeSetupSheet), findsOneWidget);
        expect(find.text('Start Topic Challenge'), findsOneWidget);
        expect(find.text('15'), findsOneWidget);

        // Switch form inside the sheet to verify form sync back to ChallengesTab.
        await _tapVisible(tester, find.text('Form 2').last);
        await _tapVisible(tester, find.text('Start Topic Challenge'));

        expect(find.byType(ChallengeSetupSheet), findsNothing);
        expect(find.byType(ChallengeSessionScreen), findsOneWidget);
        expect(find.text('Question 1 of 15'), findsOneWidget);
        expect(find.text('Form 2'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Mixed challenge opens setup sheet (default 20 questions) and starting launches ChallengeSessionScreen with 20 questions',
      (tester) async {
        final store = ChallengeSessionStore();

        await tester.pumpWidget(_buildTabApp(store: store));

        await _tapVisible(tester, find.text('Mixed challenge'));

        expect(find.byType(ChallengeSetupSheet), findsOneWidget);
        expect(find.text('Start Mixed Challenge'), findsOneWidget);
        expect(find.text('20'), findsOneWidget);

        await _tapVisible(tester, find.text('Start Mixed Challenge'));

        expect(find.byType(ChallengeSetupSheet), findsNothing);
        expect(find.byType(ChallengeSessionScreen), findsOneWidget);
        expect(find.text('Question 1 of 20'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly in HomeScreen Challenge tab on narrow 360x640 viewport',
      (tester) async {
        ChallengeSessionStore.instance.reset();
        addTearDown(ChallengeSessionStore.instance.reset);

        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        );

        await tester.tap(find.text('Challenge'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(ChallengesTab), findsOneWidget);
        expect(find.text('Ready for a challenge?'), findsOneWidget);
        expect(find.text('Quick practice'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Try Again preserves first completed run in store without double-recording on exit',
      (tester) async {
        final store = ChallengeSessionStore();
        final deterministicBank = [
          for (var i = 1; i <= 5; i++)
            ChallengeQuestion(
              id: 'det_$i',
              form: SchoolForm.form1,
              topic: ChallengeTopic.meetAlgebra,
              difficulty: 1,
              prompt: 'Question $i',
              options: const ['Correct', 'Wrong 1', 'Wrong 2', 'Wrong 3'],
              correctIndex: 0,
              hint: 'Hint $i',
              explanation: 'Explanation $i',
            ),
        ];

        await tester.pumpWidget(
          _buildTabApp(store: store, questionBank: deterministicBank),
        );

        await _tapVisible(tester, find.text('Quick practice'));

        // Run 1: answer all 5 correctly (5/5).
        for (var i = 0; i < 5; i++) {
          await _tapVisible(tester, find.text('Correct'));
          await _tapVisible(
            tester,
            find.text(i < 4 ? 'Next Question' : 'View Results'),
          );
        }

        expect(find.text('100%'), findsOneWidget);
        expect(store.totalSessionsCompleted, 1);

        // Tap Try Again, then leave mid-run 2.
        await _tapVisible(tester, find.text('Try Again'));
        expect(find.text('Question 1 of 5'), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Leave'));
        await tester.pumpAndSettle();

        // Run 1 (5/5, 100%) must still be preserved with exactly 1 session recorded.
        expect(find.byType(ChallengesTab), findsOneWidget);
        expect(store.totalSessionsCompleted, 1);
        expect(find.text('Sessions: 1'), findsOneWidget);
        expect(find.text('Best: 5/5 (100%)'), findsOneWidget);
      },
    );
  });
}
