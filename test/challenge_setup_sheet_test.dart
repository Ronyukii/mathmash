import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/screens/challenges/challenge_setup_sheet.dart';
import 'package:mathmash/services/challenge_session_store.dart';

void main() {
  Widget buildLauncher({
    required ChallengeMode mode,
    required SchoolForm initialForm,
    required ChallengeSessionStore store,
    required ValueChanged<ChallengeConfig?> onResult,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () async {
                final config = await showChallengeSetupSheet(
                  context: context,
                  mode: mode,
                  initialForm: initialForm,
                  store: store,
                );
                onResult(config);
              },
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();
  }

  group('ChallengeSetupSheet - Topic challenge', () {
    testWidgets(
      'uses expected defaults (initialForm, Meet Algebra, 15 questions, timer off)',
      (tester) async {
        final store = ChallengeSessionStore();
        ChallengeConfig? result;

        await tester.pumpWidget(
          buildLauncher(
            mode: ChallengeMode.topicChallenge,
            initialForm: SchoolForm.form2,
            store: store,
            onResult: (config) => result = config,
          ),
        );

        await openSheet(tester);

        expect(find.text('Topic challenge'), findsOneWidget);
        expect(
          find.text('Scales linearly from Easy to Hard as you progress.'),
          findsOneWidget,
        );

        for (final topic in ChallengeTopic.values) {
          expect(find.text(topic.title), findsOneWidget);
        }

        // Only the default topic (Meet Algebra) displays the check icon.
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('10'), findsOneWidget);
        expect(find.text('15'), findsOneWidget);

        final switchWidget = tester.widget<Switch>(find.byType(Switch));
        expect(switchWidget.value, isFalse);

        await tester.tap(find.text('Start Topic Challenge'));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.mode, ChallengeMode.topicChallenge);
        expect(result!.form, SchoolForm.form2);
        expect(result!.topic, ChallengeTopic.meetAlgebra);
        expect(result!.questionCount, 15);
        expect(result!.timerEnabled, isFalse);
        expect(result!.secondsPerQuestion, 45);
      },
    );

    testWidgets(
      'changing form, topic, question count, and timer returns updated ChallengeConfig',
      (tester) async {
        final store = ChallengeSessionStore();
        ChallengeConfig? result;

        await tester.pumpWidget(
          buildLauncher(
            mode: ChallengeMode.topicChallenge,
            initialForm: SchoolForm.form1,
            store: store,
            onResult: (config) => result = config,
          ),
        );

        await openSheet(tester);

        await tester.tap(find.text('Form 3'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Linear Equations'));
        await tester.tap(find.text('Linear Equations'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('10'));
        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(Switch));
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start Topic Challenge'));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.mode, ChallengeMode.topicChallenge);
        expect(result!.form, SchoolForm.form3);
        expect(result!.topic, ChallengeTopic.linearEquations);
        expect(result!.questionCount, 10);
        expect(result!.timerEnabled, isTrue);
        expect(result!.secondsPerQuestion, 45);
      },
    );

    testWidgets(
      'displays session best score badge on a topic when store has a recorded result',
      (tester) async {
        final store = ChallengeSessionStore();
        store.recordResult(
          ChallengeResult(
            config: const ChallengeConfig(
              mode: ChallengeMode.topicChallenge,
              form: SchoolForm.form1,
              topic: ChallengeTopic.algebraicExpressions,
              questionCount: 15,
            ),
            score: 12,
            totalQuestions: 15,
            bestStreak: 6,
            finalAdaptiveLevel: 3,
            elapsed: const Duration(minutes: 3),
            outcomes: const [],
          ),
        );

        await tester.pumpWidget(
          buildLauncher(
            mode: ChallengeMode.topicChallenge,
            initialForm: SchoolForm.form1,
            store: store,
            onResult: (_) {},
          ),
        );

        await openSheet(tester);

        expect(find.text('Best: 12/15'), findsOneWidget);
        // Unplayed topics continue showing their difficultyTag.
        expect(find.text('Beginner'), findsNWidgets(2));
        expect(find.text('Intermediate'), findsOneWidget);
        expect(find.text('Advanced'), findsOneWidget);

        // Switching to Form 2 (unplayed) switches that topic back to Intermediate.
        await tester.tap(find.text('Form 2'));
        await tester.pumpAndSettle();

        expect(find.text('Best: 12/15'), findsNothing);
        expect(find.text('Intermediate'), findsNWidgets(2));
      },
    );
  });

  group('ChallengeSetupSheet - Mixed challenge', () {
    testWidgets(
      'hides topic selector, defaults to 20 questions, and returns expected ChallengeConfig',
      (tester) async {
        final store = ChallengeSessionStore();
        ChallengeConfig? result;

        await tester.pumpWidget(
          buildLauncher(
            mode: ChallengeMode.mixedChallenge,
            initialForm: SchoolForm.form1,
            store: store,
            onResult: (config) => result = config,
          ),
        );

        await openSheet(tester);

        expect(find.text('Mixed challenge'), findsOneWidget);
        expect(
          find.text('Questions across all 5 topics with varied difficulty.'),
          findsOneWidget,
        );

        // Topic selector must be hidden in Mixed Challenge mode.
        expect(find.text('CHOOSE TOPIC'), findsNothing);
        for (final topic in ChallengeTopic.values) {
          expect(find.text(topic.title), findsNothing);
        }

        expect(find.text('10'), findsOneWidget);
        expect(find.text('15'), findsOneWidget);
        expect(find.text('20'), findsOneWidget);

        await tester.tap(find.text('Start Mixed Challenge'));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.mode, ChallengeMode.mixedChallenge);
        expect(result!.form, SchoolForm.form1);
        expect(result!.topic, isNull);
        expect(result!.questionCount, 20);
        expect(result!.timerEnabled, isFalse);
        expect(result!.secondsPerQuestion, 45);
      },
    );

    testWidgets('allows changing form, count, and timer in Mixed challenge', (
      tester,
    ) async {
      final store = ChallengeSessionStore();
      ChallengeConfig? result;

      await tester.pumpWidget(
        buildLauncher(
          mode: ChallengeMode.mixedChallenge,
          initialForm: SchoolForm.form1,
          store: store,
          onResult: (config) => result = config,
        ),
      );

      await openSheet(tester);

      await tester.tap(find.text('Form 2'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Mixed Challenge'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.mode, ChallengeMode.mixedChallenge);
      expect(result!.form, SchoolForm.form2);
      expect(result!.topic, isNull);
      expect(result!.questionCount, 15);
      expect(result!.timerEnabled, isTrue);
      expect(result!.secondsPerQuestion, 45);
    });
  });

  testWidgets('does not overflow on compact screens', (tester) async {
    tester.view.physicalSize = const Size(360, 560);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = ChallengeSessionStore();

    await tester.pumpWidget(
      buildLauncher(
        mode: ChallengeMode.topicChallenge,
        initialForm: SchoolForm.form1,
        store: store,
        onResult: (_) {},
      ),
    );

    await openSheet(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Start Topic Challenge'), findsOneWidget);
  });
}
