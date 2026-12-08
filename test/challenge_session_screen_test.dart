import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/screens/challenges/challenge_result_view.dart';
import 'package:mathmash/screens/challenges/challenge_session_screen.dart';
import 'package:mathmash/theme/app_theme.dart';

List<ChallengeQuestion> _buildBank({
  SchoolForm form = SchoolForm.form1,
  int perDifficultyPerTopic = 3,
}) {
  final questions = <ChallengeQuestion>[];
  for (final topic in ChallengeTopic.values) {
    for (var difficulty = 1; difficulty <= 3; difficulty++) {
      for (var i = 1; i <= perDifficultyPerTopic; i++) {
        questions.add(
          ChallengeQuestion(
            id: '${form.shortLabel}_${topic.id}_d${difficulty}_$i',
            form: form,
            topic: topic,
            difficulty: difficulty,
            prompt: 'Solve ${topic.title} L$difficulty #$i: x + $i = ${i + 2}',
            options: const ['2', '3', '4', '5'],
            correctIndex: 0,
            hint: 'Hint for ${topic.title} L$difficulty #$i',
            explanation: 'Subtract $i from both sides to get x = 2.',
          ),
        );
      }
    }
  }
  return questions;
}

Widget _wrapWithHost({
  required WidgetBuilder sessionBuilder,
  void Function(ChallengeResult?)? onResult,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              final result = await Navigator.push<ChallengeResult>(
                context,
                MaterialPageRoute(builder: sessionBuilder),
              );
              onResult?.call(result);
            },
            child: const Text('Launch Challenge'),
          ),
        ),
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
  testWidgets(
    'Quick practice handles hint toggle, streak/score updates, adaptive level up, and returns ChallengeResult',
    (tester) async {
      final bank = _buildBank(perDifficultyPerTopic: 3);
      const config = ChallengeConfig(
        mode: ChallengeMode.quickPractice,
        form: SchoolForm.form1,
        questionCount: 4,
      );

      ChallengeResult? returnedResult;
      var resultReturned = false;

      await tester.pumpWidget(
        _wrapWithHost(
          sessionBuilder: (_) => ChallengeSessionScreen(
            config: config,
            questionBank: bank,
          ),
          onResult: (res) {
            resultReturned = true;
            returnedResult = res;
          },
        ),
      );

      await tester.tap(find.text('Launch Challenge'));
      await tester.pumpAndSettle();

      // Starts at Question 1 of 4, Level 1 (Easy).
      expect(find.text('Quick practice'), findsOneWidget);
      expect(find.text('Form 1'), findsOneWidget);
      expect(find.text('Question 1 of 4'), findsOneWidget);
      expect(find.text('Easy • L1'), findsOneWidget);
      expect(find.text('Score: 0'), findsOneWidget);
      expect(find.text('Streak: 0'), findsOneWidget);

      // Toggle hint on Q1 -> hint visible; toggle off -> hidden.
      await _tapVisible(tester, find.text('Show hint'));
      expect(find.textContaining('Hint for '), findsOneWidget);
      expect(find.text('Hide hint'), findsOneWidget);
      await _tapVisible(tester, find.text('Hide hint'));
      expect(find.textContaining('Hint for '), findsNothing);

      // Answer Q1 correctly (usedHint was true, so streak=1, level stays 1).
      await _tapVisible(tester, find.text('2'));
      expect(find.text('Score: 1'), findsOneWidget);
      expect(find.text('Streak: 1'), findsOneWidget);
      expect(find.text('Correct! Well done.'), findsOneWidget);

      // Hint button should be disabled once answered.
      final hintButton = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.text('Show hint'),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(hintButton.onPressed, isNull);

      await _tapVisible(tester, find.text('Next Question'));

      // Q2: still Easy • L1. Answer without hint -> streak 2, still need 2 unhinted for L2.
      expect(find.text('Question 2 of 4'), findsOneWidget);
      expect(find.text('Easy • L1'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      expect(find.text('Score: 2'), findsOneWidget);
      expect(find.text('Streak: 2'), findsOneWidget);
      await _tapVisible(tester, find.text('Next Question'));

      // Q3: answer without hint -> 2nd consecutive unhinted correct -> adaptive Level 2!
      expect(find.text('Question 3 of 4'), findsOneWidget);
      expect(find.text('Easy • L1'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      expect(find.text('Score: 3'), findsOneWidget);
      expect(find.text('Streak: 3'), findsOneWidget);
      expect(
        find.text('Level up! Difficulty increased to Level 2'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.text('Next Question'));

      // Q4: dynamically picked at Level 2 (Medium • L2). Answer wrong ('3').
      expect(find.text('Question 4 of 4'), findsOneWidget);
      expect(find.text('Medium • L2'), findsOneWidget);
      await _tapVisible(tester, find.text('3'));
      expect(find.text('Score: 3'), findsOneWidget);
      expect(find.text('Streak: 0'), findsOneWidget);
      expect(find.text('Not quite. Check the explanation below.'), findsOneWidget);

      await _tapVisible(tester, find.text('View Results'));

      // Results view rendered.
      expect(find.byType(ChallengeResultView), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('Breakdown by Difficulty'), findsOneWidget);

      await _tapVisible(tester, find.text('Back to Challenges'));

      expect(resultReturned, isTrue);
      expect(returnedResult, isNotNull);
      expect(returnedResult!.score, 3);
      expect(returnedResult!.totalQuestions, 4);
      expect(returnedResult!.bestStreak, 3);
      expect(returnedResult!.finalAdaptiveLevel, 2);
      expect(returnedResult!.outcomes.length, 4);
      expect(returnedResult!.outcomes.first.usedHint, isTrue);
    },
  );

  testWidgets(
    'Topic challenge scales difficulty linearly Easy -> Medium -> Hard with transition banners',
    (tester) async {
      final bank = _buildBank(
        form: SchoolForm.form2,
        perDifficultyPerTopic: 3,
      );
      const config = ChallengeConfig(
        mode: ChallengeMode.topicChallenge,
        form: SchoolForm.form2,
        topic: ChallengeTopic.linearEquations,
        questionCount: 6,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChallengeSessionScreen(
            config: config,
            questionBank: bank,
          ),
        ),
      );

      // Q1 & Q2: Easy • L1 (answering 2 right must NOT show adaptive level-up banner in Topic mode)
      expect(find.text('Topic challenge'), findsOneWidget);
      expect(find.text('Form 2'), findsOneWidget);
      expect(find.text('Linear Equations'), findsOneWidget);
      expect(find.text('Easy • L1'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('Next Question'));

      expect(find.text('Question 2 of 6'), findsOneWidget);
      expect(find.text('Easy • L1'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      expect(
        find.textContaining('Level up! Difficulty increased'),
        findsNothing,
      );
      await _tapVisible(tester, find.text('Next Question'));

      // Q3 & Q4: Medium • L2 with transition banner on Q3
      expect(find.text('Question 3 of 6'), findsOneWidget);
      expect(find.text('Medium • L2'), findsOneWidget);
      expect(find.text('Difficulty scaled up to Medium!'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('Next Question'));

      expect(find.text('Question 4 of 6'), findsOneWidget);
      expect(find.text('Medium • L2'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('Next Question'));

      // Q5 & Q6: Hard • L3 with transition banner on Q5
      expect(find.text('Question 5 of 6'), findsOneWidget);
      expect(find.text('Hard • L3'), findsOneWidget);
      expect(find.text('Difficulty scaled up to Hard!'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('Next Question'));

      expect(find.text('Question 6 of 6'), findsOneWidget);
      expect(find.text('Hard • L3'), findsOneWidget);
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('View Results'));

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('6/6'), findsOneWidget);
      // Non-adaptive Topic challenge result omits adaptive level label.
      expect(find.text('Accuracy'), findsOneWidget);
      expect(find.textContaining('Accuracy • Level'), findsNothing);
    },
  );

  testWidgets(
    'Timer toggle enables countdown mid-session and timeout auto-reveals answer',
    (tester) async {
      final bank = _buildBank(perDifficultyPerTopic: 2);
      const config = ChallengeConfig(
        mode: ChallengeMode.quickPractice,
        form: SchoolForm.form1,
        questionCount: 2,
        timerEnabled: false,
        secondsPerQuestion: 4,
      );

      ChallengeResult? returnedResult;

      await tester.pumpWidget(
        _wrapWithHost(
          sessionBuilder: (_) => ChallengeSessionScreen(
            config: config,
            questionBank: bank,
          ),
          onResult: (res) => returnedResult = res,
        ),
      );

      await tester.tap(find.text('Launch Challenge'));
      await tester.pumpAndSettle();

      // Timer initially off.
      expect(find.text('0:04'), findsNothing);
      expect(find.byIcon(Icons.timer_outlined), findsOneWidget);

      // Toggle timer ON via AppBar action.
      await tester.tap(find.byTooltip('Turn timer on'));
      await tester.pump();
      expect(find.text('0:04'), findsOneWidget);
      expect(find.byIcon(Icons.timer_rounded), findsOneWidget);

      // Advance 2 seconds -> 0:02.
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0:02'), findsOneWidget);

      // Advance 2 more seconds -> hits 0 -> Time's up!
      await tester.pump(const Duration(seconds: 2));
      expect(find.text("Time's up!"), findsOneWidget);
      expect(find.text('Next Question'), findsOneWidget);
      expect(find.text('Score: 0'), findsOneWidget);

      // Move to Q2 and toggle timer OFF mid-question before timeout.
      await _tapVisible(tester, find.text('Next Question'));
      expect(find.text('0:04'), findsOneWidget);

      await tester.tap(find.byTooltip('Turn timer off'));
      await tester.pump();
      expect(find.text('0:04'), findsNothing);

      // Wait longer than 4s -> should NOT time out since timer is off.
      await tester.pump(const Duration(seconds: 6));
      expect(find.text("Time's up!"), findsNothing);

      // Answer Q2 correctly and finish.
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('View Results'));
      await _tapVisible(tester, find.text('Back to Challenges'));

      expect(returnedResult, isNotNull);
      expect(returnedResult!.outcomes[0].timedOut, isTrue);
      expect(returnedResult!.outcomes[0].isCorrect, isFalse);
      expect(returnedResult!.outcomes[0].selectedIndex, isNull);
      expect(returnedResult!.outcomes[1].timedOut, isFalse);
      expect(returnedResult!.outcomes[1].isCorrect, isTrue);
    },
  );

  testWidgets(
    'Try Again resets session state cleanly',
    (tester) async {
      final bank = _buildBank(perDifficultyPerTopic: 2);
      const config = ChallengeConfig(
        mode: ChallengeMode.quickPractice,
        form: SchoolForm.form1,
        questionCount: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChallengeSessionScreen(
            config: config,
            questionBank: bank,
          ),
        ),
      );

      // Complete first attempt with 2/2.
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('Next Question'));
      await _tapVisible(tester, find.text('2'));
      await _tapVisible(tester, find.text('View Results'));

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('2/2'), findsNWidgets(2));

      // Tap Try Again.
      await _tapVisible(tester, find.text('Try Again'));

      expect(find.byType(ChallengeResultView), findsNothing);
      expect(find.text('Question 1 of 2'), findsOneWidget);
      expect(find.text('Score: 0'), findsOneWidget);
      expect(find.text('Streak: 0'), findsOneWidget);
      expect(find.text('Easy • L1'), findsOneWidget);
    },
  );

  testWidgets(
    'Mixed challenge renders topic breakdown and back confirmation dialog protects in-progress session',
    (tester) async {
      final bank = _buildBank(perDifficultyPerTopic: 1);
      const config = ChallengeConfig(
        mode: ChallengeMode.mixedChallenge,
        form: SchoolForm.form1,
        questionCount: 5,
      );

      ChallengeResult? returnedResult;
      var popCalled = false;

      await tester.pumpWidget(
        _wrapWithHost(
          sessionBuilder: (_) => ChallengeSessionScreen(
            config: config,
            questionBank: bank,
          ),
          onResult: (res) {
            popCalled = true;
            returnedResult = res;
          },
        ),
      );

      await tester.tap(find.text('Launch Challenge'));
      await tester.pumpAndSettle();

      // Tap AppBar back mid-challenge -> confirmation dialog appears.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Leave challenge?'), findsOneWidget);
      expect(
        find.text("Your progress in this session won't be counted."),
        findsOneWidget,
      );

      // Cancel stays in session.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 5'), findsOneWidget);

      // Complete all 5 mixed questions.
      for (var i = 0; i < 5; i++) {
        await _tapVisible(tester, find.text('2'));
        await _tapVisible(
          tester,
          find.text(i == 4 ? 'View Results' : 'Next Question'),
        );
      }

      expect(find.text('Breakdown by Topic'), findsOneWidget);
      await _tapVisible(tester, find.text('Back to Challenges'));
      expect(popCalled, isTrue);
      expect(returnedResult?.totalQuestions, 5);
    },
  );

  testWidgets(
    'Handles smaller-than-requested or empty question bank gracefully without overflow on compact screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Only 2 questions in bank for quickPractice requesting 5.
      final smallBank = [
        const ChallengeQuestion(
          id: 'only_1',
          form: SchoolForm.form1,
          topic: ChallengeTopic.meetAlgebra,
          difficulty: 1,
          prompt: 'If a = 4, what is a + 3?',
          options: ['7', '6', '5', '8'],
          correctIndex: 0,
          hint: 'Substitute 4 for a.',
          explanation: '4 + 3 = 7.',
        ),
        const ChallengeQuestion(
          id: 'only_2',
          form: SchoolForm.form1,
          topic: ChallengeTopic.algebraicTerms,
          difficulty: 2,
          prompt: 'What is the coefficient of x in 5x?',
          options: ['5', 'x', '1', '0'],
          correctIndex: 0,
          hint: 'Look at the number before x.',
          explanation: 'The coefficient of x in 5x is 5.',
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: ChallengeSessionScreen(
            config: ChallengeConfig(
              mode: ChallengeMode.quickPractice,
              form: SchoolForm.form1,
              questionCount: 5,
            ),
            questionBank: [],
          ),
        ),
      );
      expect(find.text('No questions available'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChallengeSessionScreen(
            key: const ValueKey('small_bank'),
            config: const ChallengeConfig(
              mode: ChallengeMode.quickPractice,
              form: SchoolForm.form1,
              questionCount: 5,
            ),
            questionBank: smallBank,
          ),
        ),
      );

      expect(find.text('Question 1 of 2'), findsOneWidget);
      await _tapVisible(tester, find.text('Show hint'));
      await _tapVisible(tester, find.text('7'));
      await _tapVisible(tester, find.text('Next Question'));

      expect(find.text('Question 2 of 2'), findsOneWidget);
      await _tapVisible(tester, find.text('5'));
      await _tapVisible(tester, find.text('View Results'));

      expect(find.text('2/2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Countdown timer pauses while Leave confirmation dialog is open and resumes from remaining seconds',
    (tester) async {
      final bank = _buildBank(perDifficultyPerTopic: 2);
      const config = ChallengeConfig(
        mode: ChallengeMode.quickPractice,
        form: SchoolForm.form1,
        questionCount: 2,
        timerEnabled: true,
        secondsPerQuestion: 4,
      );

      await tester.pumpWidget(
        _wrapWithHost(
          sessionBuilder: (_) => ChallengeSessionScreen(
            config: config,
            questionBank: bank,
          ),
        ),
      );

      await tester.tap(find.text('Launch Challenge'));
      await tester.pumpAndSettle();

      expect(find.text('0:04'), findsOneWidget);

      // Let 2 seconds elapse -> 0:02 remaining.
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0:02'), findsOneWidget);

      // Open Leave dialog -> timer must pause.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Leave challenge?'), findsOneWidget);

      // Wait 5 seconds while dialog is open -> must NOT time out.
      await tester.pump(const Duration(seconds: 5));
      expect(find.text("Time's up!"), findsNothing);

      // Cancel dialog -> resumes at 0:02 (not reset to 0:04).
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('0:02'), findsOneWidget);
      expect(find.text("Time's up!"), findsNothing);

      // Advance 1 second -> 0:01, then 1 more -> Time's up!
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:01'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Time's up!"), findsOneWidget);
    },
  );

  testWidgets(
    'ChallengeResultView renders cleanly with long stat values on narrow 360x640 viewport',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final result = ChallengeResult(
        config: const ChallengeConfig(
          mode: ChallengeMode.mixedChallenge,
          form: SchoolForm.form3,
          questionCount: 20,
        ),
        score: 20,
        totalQuestions: 20,
        bestStreak: 20,
        finalAdaptiveLevel: 3,
        elapsed: const Duration(minutes: 12, seconds: 34),
        outcomes: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ChallengeResultView(
              result: result,
              onTryAgain: () {},
              onBackToChallenges: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('20/20'), findsOneWidget);
      expect(find.text('12m 34s'), findsOneWidget);
      expect(find.text('Accuracy'), findsOneWidget);
      expect(find.textContaining('Accuracy • Level'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
