import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/adaptive_learning_service.dart';
import '../../services/progress_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/math_graphics.dart';
import '../../widgets/common/quiz_feedback_effects.dart';

class ExerciseQuestion {
  final String question;
  final List<String> options;
  final int correctAnswer;
  final String hint;
  final String explanation;
  final int difficulty;

  const ExerciseQuestion({
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.hint,
    required this.explanation,
    this.difficulty = 1,
  });
}

class ExerciseScreen extends StatefulWidget {
  final String title;
  final String topic;
  final String exerciseId;
  final List<ExerciseQuestion> questions;
  final String topicId;

  const ExerciseScreen({
    super.key,
    required this.title,
    required this.topic,
    required this.exerciseId,
    required this.questions,
    required this.topicId,
  });

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  int currentQuestion = 0;
  int score = 0;
  int attempts = 0;
  int? selectedAnswer;
  int currentDifficulty = 1;

  bool answered = false;
  bool showHint = false;
  bool usedHintOnCurrentQuestion = false;
  bool completed = false;
  bool isSaving = false;

  int _effectTick = 0;
  bool _lastAnswerCorrect = false;
  int _wrongShakeTick = 0;
  Future<void>? _pendingRecordFuture;

  ExerciseQuestion get question => widget.questions[currentQuestion];

  @override
  void initState() {
    super.initState();
    loadDifficulty();
  }

  Future<void> loadDifficulty() async {
    try {
      final level = await AdaptiveLearningService.getDifficultyLevel(
        widget.topicId,
      );
      if (!mounted) return;
      setState(() {
        currentDifficulty = level;
      });
    } catch (_) {
      // Keep default level 1 if storage is unavailable.
    }
  }

  Future<void> selectAnswer(int index) async {
    if (answered) return;

    final isCorrect = index == question.correctAnswer;

    if (isCorrect) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }

    setState(() {
      selectedAnswer = index;
      answered = true;
      attempts++;
      _effectTick++;
      _lastAnswerCorrect = isCorrect;
      if (isCorrect) {
        score++;
      } else {
        _wrongShakeTick++;
      }
    });

    final recordFuture = _persistAdaptiveAnswer(isCorrect);
    _pendingRecordFuture = recordFuture;
    await recordFuture;
    if (identical(_pendingRecordFuture, recordFuture)) {
      _pendingRecordFuture = null;
    }
  }

  Future<void> _persistAdaptiveAnswer(bool isCorrect) async {
    try {
      final updatedProgress = await AdaptiveLearningService.recordAnswer(
        topicId: widget.topicId,
        isCorrect: isCorrect,
        usedHint: usedHintOnCurrentQuestion,
      );

      if (!mounted) return;

      setState(() {
        currentDifficulty = updatedProgress.difficultyLevel;
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update learning progress.'),
        ),
      );
    }
  }

  Future<void> nextQuestion() async {
    if (currentQuestion < widget.questions.length - 1) {
      setState(() {
        currentQuestion++;
        selectedAnswer = null;
        answered = false;
        showHint = false;
        usedHintOnCurrentQuestion = false;
      });
    } else {
      if (isSaving) return;

      setState(() {
        isSaving = true;
      });

      final pending = _pendingRecordFuture;
      if (pending != null) {
        await pending;
      }

      try {
        await ProgressService.saveExerciseResult(
          exerciseId: widget.exerciseId,
          score: score,
          totalQuestions: widget.questions.length,
        );
      } catch (_) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to save your progress.'),
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        isSaving = false;
        completed = true;
      });
    }
  }

  void restartExercise() {
    setState(() {
      currentQuestion = 0;
      score = 0;
      attempts = 0;
      selectedAnswer = null;
      answered = false;
      showHint = false;
      usedHintOnCurrentQuestion = false;
      completed = false;
      isSaving = false;
      _effectTick = 0;
      _wrongShakeTick = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.quizPurpleTop,
                    AppColors.quizPurpleMid,
                    AppColors.quizPurpleBottom,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: MathPatternOverlay(
              color: AppColors.white,
              opacity: 0.11,
              showGraph: true,
            ),
          ),
          SafeArea(
            child: completed ? buildResultScreen() : buildExercise(),
          ),
          Positioned.fill(
            child: QuizFeedbackBurstOverlay(
              effectTick: _effectTick,
              isCorrect: _lastAnswerCorrect,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildExercise() {
    if (widget.questions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No questions available',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please check back later or try another topic.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedText),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                  child: const Text('Back to Learning'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final progress = (currentQuestion + 1) / widget.questions.length;
    final isCorrectSelected = selectedAnswer == question.correctAnswer;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: Row(
            children: [
              Material(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(11),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  child: const Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      widget.topic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Score: $score',
                  style: const TextStyle(
                    color: AppColors.quizYellow,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QuizProgressBar(value: progress, height: 10),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Question ${currentQuestion + 1} of ${widget.questions.length}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: AppColors.quizYellow,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Level $currentDifficulty',
                          style: const TextStyle(
                            color: AppColors.quizYellow,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                QuizShakeContainer(
                  shakeTick: _wrongShakeTick,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 26,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.arcadeBg.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Solve this question',
                          style: TextStyle(
                            color: AppColors.purple.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          question.question,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.dark,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: answered
                        ? null
                        : () {
                            setState(() {
                              showHint = !showHint;
                              if (showHint) {
                                usedHintOnCurrentQuestion = true;
                              }
                            });
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.white,
                      disabledForegroundColor:
                          AppColors.white.withValues(alpha: 0.45),
                      side: BorderSide(
                        color: AppColors.white.withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                    label: Text(showHint ? 'Hide hint' : 'Show hint'),
                  ),
                ),
                if (showHint && !answered) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.quizYellow.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      question.hint,
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                for (var index = 0; index < question.options.length; index++) ...[
                  QuizAnswerOptionTile(
                    index: index,
                    label: question.options[index],
                    answered: answered,
                    isSelected: index == selectedAnswer,
                    isCorrect: index == question.correctAnswer,
                    onTap: () => selectAnswer(index),
                  ),
                  if (index < question.options.length - 1)
                    const SizedBox(height: 12),
                ],
                if (answered) ...[
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isCorrectSelected
                            ? AppColors.quizCorrect
                            : AppColors.quizWrong,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isCorrectSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.error_rounded,
                              color: isCorrectSelected
                                  ? AppColors.quizCorrect
                                  : AppColors.quizWrong,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isCorrectSelected
                                    ? 'Correct! Well done.'
                                    : 'Not quite. Try to understand why.',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.dark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          question.explanation,
                          style: const TextStyle(
                            color: AppColors.dark,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : nextQuestion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      child: Text(
                        currentQuestion == widget.questions.length - 1
                            ? 'View Results'
                            : 'Next Question',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildResultScreen() {
    final percentage = widget.questions.isEmpty
        ? 0
        : (score / widget.questions.length * 100).round();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.quizYellow,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.arcadeBg.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                percentage >= 60 ? Icons.emoji_events_rounded : Icons.school,
                size: 46,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Exercise Completed!',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have completed ${widget.title}.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.85),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    '$percentage%',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'Accuracy',
                    style: TextStyle(
                      color: Colors.black54,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '$score / ${widget.questions.length} correct answers',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Answers attempted: $attempts',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: restartExercise,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.quizYellow,
                  foregroundColor: AppColors.arcadeBg,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: const Text('Try Again'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context, {
                'score': score,
                'total': widget.questions.length,
                'percentage': percentage,
              }),
              style: TextButton.styleFrom(foregroundColor: AppColors.white),
              child: const Text(
                'Back to Learning',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
