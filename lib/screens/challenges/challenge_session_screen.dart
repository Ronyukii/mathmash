import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/challenge_models.dart';
import '../../services/adaptive_learning_service.dart';
import '../../services/adaptive_question_generator.dart';
import '../../services/challenge_engine.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/math_graphics.dart';
import '../../widgets/common/quiz_feedback_effects.dart';
import 'challenge_result_view.dart';

class ChallengeSessionScreen extends StatefulWidget {
  final ChallengeConfig config;
  final List<ChallengeQuestion> questionBank;
  final ValueChanged<ChallengeResult>? onSessionCompleted;
  final Random? random;
  final bool? useAdaptiveGenerator;

  const ChallengeSessionScreen({
    super.key,
    required this.config,
    required this.questionBank,
    this.onSessionCompleted,
    this.random,
    this.useAdaptiveGenerator,
  });

  @override
  State<ChallengeSessionScreen> createState() => _ChallengeSessionScreenState();
}

class _ChallengeSessionScreenState extends State<ChallengeSessionScreen> {
  late AdaptiveTracker _adaptiveTracker;
  late AdaptiveQuestionGenerator _adaptiveGenerator;
  final Stopwatch _sessionStopwatch = Stopwatch();

  List<ChallengeQuestion> _questions = [];
  final Set<String> _usedIds = {};
  final List<ChallengeQuestionOutcome> _outcomes = [];

  int _totalPlannedQuestions = 0;
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedIndex;
  bool _answered = false;
  bool _timedOut = false;
  bool _showHint = false;
  bool _usedHintThisQuestion = false;
  bool _completed = false;
  ChallengeResult? _result;

  String? _bannerMessage;
  bool _bannerIsPositive = true;

  int _effectTick = 0;
  bool _lastAnswerCorrect = false;
  int _wrongShakeTick = 0;

  late bool _timerEnabled;
  late int _secondsRemaining;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _timerEnabled = widget.config.timerEnabled;
    _secondsRemaining = widget.config.secondsPerQuestion;
    _adaptiveTracker = AdaptiveTracker();
    _adaptiveGenerator = AdaptiveQuestionGenerator(
      random: widget.random ?? Random(),
    );
    _initSession();
  }

  @override
  void dispose() {
    _cancelCountdownTimer();
    _sessionStopwatch.stop();
    super.dispose();
  }

  bool _matchesConfigFilter(ChallengeQuestion question) {
    if (question.form != widget.config.form) return false;
    if (widget.config.mode == ChallengeMode.topicChallenge &&
        widget.config.topic != null &&
        question.topic != widget.config.topic) {
      return false;
    }
    return true;
  }

  bool get _shouldUseAdaptiveGenerator {
    if (widget.useAdaptiveGenerator != null) {
      return widget.useAdaptiveGenerator!;
    }
    // Allow topic-targeted adaptive Quick Practice with an empty bank
    // (e.g., adaptive_flow_test.dart) to generate questions dynamically,
    // while preserving explicit empty-bank tests (topic == null) and
    // deterministic fixture questionBank tests.
    return widget.config.mode == ChallengeMode.quickPractice &&
        widget.questionBank.isEmpty &&
        widget.config.topic != null;
  }

  ChallengeTopic? _resolveAdaptiveTopic(int questionIndex) {
    if (widget.config.topic != null) {
      return widget.config.topic;
    }
    if (ChallengeTopic.values.isEmpty) {
      return null;
    }
    return ChallengeTopic.values[questionIndex % ChallengeTopic.values.length];
  }

  ChallengeQuestion? _pullAdaptiveQuestion({
    required int targetDifficulty,
    required int questionIndex,
  }) {
    final useGenerator = _shouldUseAdaptiveGenerator;
    return ChallengeEngine.pickNextAdaptiveQuestion(
      form: widget.config.form,
      targetDifficulty: targetDifficulty,
      usedIds: _usedIds,
      bank: widget.questionBank,
      topic: useGenerator
          ? _resolveAdaptiveTopic(questionIndex)
          : widget.config.topic,
      random: widget.random,
      generator: useGenerator ? _adaptiveGenerator : null,
      useGenerator: useGenerator,
    );
  }

  Future<void> _persistAdaptiveAnswer({
    required String topicId,
    required bool isCorrect,
    required bool usedHint,
  }) async {
    try {
      await AdaptiveLearningService.recordAnswer(
        topicId: topicId,
        isCorrect: isCorrect,
        usedHint: usedHint,
      );
    } catch (_) {
      // Ignore persistence errors when local storage plugin is unavailable
      // (e.g., widget tests without mocked SharedPreferences).
    }
  }

  void _initSession() {
    _cancelCountdownTimer();
    _adaptiveTracker.reset();
    _usedIds.clear();
    _outcomes.clear();
    _currentIndex = 0;
    _score = 0;
    _selectedIndex = null;
    _answered = false;
    _timedOut = false;
    _showHint = false;
    _usedHintThisQuestion = false;
    _completed = false;
    _result = null;
    _bannerMessage = null;
    _bannerIsPositive = true;
    _effectTick = 0;
    _wrongShakeTick = 0;
    _secondsRemaining = widget.config.secondsPerQuestion;

    if (widget.config.mode == ChallengeMode.quickPractice) {
      final availableUniqueIds = widget.questionBank
          .where(_matchesConfigFilter)
          .map((q) => q.id)
          .toSet();
      _totalPlannedQuestions = _shouldUseAdaptiveGenerator
          ? widget.config.questionCount
          : min(widget.config.questionCount, availableUniqueIds.length);

      if (_totalPlannedQuestions > 0) {
        final first = _pullAdaptiveQuestion(
          targetDifficulty: _adaptiveTracker.level,
          questionIndex: 0,
        );
        if (first != null) {
          _questions = [first];
          _usedIds.add(first.id);
        } else {
          final fallback = ChallengeEngine.buildSessionQuestions(
            config: widget.config,
            bank: widget.questionBank,
          );
          _questions = fallback.isEmpty ? [] : [fallback.first];
          _totalPlannedQuestions = min(
            widget.config.questionCount,
            fallback.length,
          );
          if (_questions.isNotEmpty) {
            _usedIds.add(_questions.first.id);
          }
        }
      } else {
        _questions = [];
      }
    } else {
      _questions = ChallengeEngine.buildSessionQuestions(
        config: widget.config,
        bank: widget.questionBank,
      );
      _totalPlannedQuestions = _questions.length;
    }

    _sessionStopwatch
      ..reset()
      ..start();

    _startCountdownIfNeeded();
  }

  void _cancelCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  bool get _isAdaptiveMode => widget.config.mode == ChallengeMode.quickPractice;

  void _startCountdownIfNeeded({bool resetSeconds = true}) {
    _cancelCountdownTimer();
    if (!_timerEnabled || _answered || _completed || _questions.isEmpty) {
      return;
    }
    if (resetSeconds) {
      _secondsRemaining = widget.config.secondsPerQuestion;
    }
    if (_secondsRemaining <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleTimeout();
      });
      return;
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _answered || _completed || !_timerEnabled) {
        _cancelCountdownTimer();
        return;
      }
      if (_secondsRemaining <= 1) {
        _cancelCountdownTimer();
        _handleTimeout();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  void _toggleTimer() {
    setState(() {
      _timerEnabled = !_timerEnabled;
    });
    if (_timerEnabled) {
      _startCountdownIfNeeded(resetSeconds: false);
    } else {
      _cancelCountdownTimer();
    }
  }

  void _handleTimeout() {
    if (_answered || _completed || _questions.isEmpty) return;
    _cancelCountdownTimer();

    final question = _currentQuestion;
    final usedHint = _usedHintThisQuestion;
    final update = _adaptiveTracker.recordAnswer(
      isCorrect: false,
      usedHint: usedHint,
    );

    _outcomes.add(
      ChallengeQuestionOutcome(
        question: question,
        selectedIndex: null,
        isCorrect: false,
        usedHint: usedHint,
        timedOut: true,
      ),
    );

    HapticFeedback.heavyImpact();

    setState(() {
      _secondsRemaining = 0;
      _selectedIndex = null;
      _answered = true;
      _timedOut = true;
      _effectTick++;
      _lastAnswerCorrect = false;
      _wrongShakeTick++;
      _bannerMessage = _isAdaptiveMode ? update.feedback : null;
      _bannerIsPositive = !_isAdaptiveMode || !update.leveledDown;
    });

    unawaited(
      _persistAdaptiveAnswer(
        topicId: question.topic.id,
        isCorrect: false,
        usedHint: usedHint,
      ),
    );
  }

  void _selectAnswer(int index) {
    if (_answered || _completed || _questions.isEmpty) return;
    _cancelCountdownTimer();

    final question = _currentQuestion;
    final isCorrect = index == question.correctIndex;
    final usedHint = _usedHintThisQuestion;
    final update = _adaptiveTracker.recordAnswer(
      isCorrect: isCorrect,
      usedHint: usedHint,
    );

    _outcomes.add(
      ChallengeQuestionOutcome(
        question: question,
        selectedIndex: index,
        isCorrect: isCorrect,
        usedHint: usedHint,
        timedOut: false,
      ),
    );

    if (isCorrect) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }

    setState(() {
      _selectedIndex = index;
      _answered = true;
      _timedOut = false;
      _effectTick++;
      _lastAnswerCorrect = isCorrect;
      if (isCorrect) {
        _score++;
      } else {
        _wrongShakeTick++;
      }
      _bannerMessage = _isAdaptiveMode ? update.feedback : null;
      _bannerIsPositive = !_isAdaptiveMode || !update.leveledDown;
    });

    unawaited(
      _persistAdaptiveAnswer(
        topicId: question.topic.id,
        isCorrect: isCorrect,
        usedHint: usedHint,
      ),
    );
  }

  void _toggleHint() {
    if (_answered) return;
    setState(() {
      _showHint = !_showHint;
      if (_showHint) {
        _usedHintThisQuestion = true;
      }
    });
  }

  void _nextQuestion() {
    if (_completed) return;

    final prevQuestion = _currentQuestion;

    if (widget.config.mode == ChallengeMode.quickPractice) {
      if (_currentIndex + 1 < _totalPlannedQuestions) {
        final next = _pullAdaptiveQuestion(
          targetDifficulty: _adaptiveTracker.level,
          questionIndex: _currentIndex + 1,
        );
        if (next != null) {
          _usedIds.add(next.id);
          setState(() {
            _questions.add(next);
            _currentIndex++;
            _selectedIndex = null;
            _answered = false;
            _timedOut = false;
            _showHint = false;
            _usedHintThisQuestion = false;
            _bannerMessage = null;
            _bannerIsPositive = true;
            _secondsRemaining = widget.config.secondsPerQuestion;
          });
          _startCountdownIfNeeded();
          return;
        }
      }
      _completeSession();
      return;
    }

    if (_currentIndex + 1 < _questions.length) {
      final nextQuestion = _questions[_currentIndex + 1];
      String? tierBanner;
      if (widget.config.mode == ChallengeMode.topicChallenge &&
          nextQuestion.difficulty > prevQuestion.difficulty) {
        tierBanner =
            'Difficulty scaled up to ${difficultyLabel(nextQuestion.difficulty)}!';
      }

      setState(() {
        _currentIndex++;
        _selectedIndex = null;
        _answered = false;
        _timedOut = false;
        _showHint = false;
        _usedHintThisQuestion = false;
        _bannerMessage = tierBanner;
        _bannerIsPositive = true;
        _secondsRemaining = widget.config.secondsPerQuestion;
      });
      _startCountdownIfNeeded();
    } else {
      _completeSession();
    }
  }

  void _completeSession() {
    _cancelCountdownTimer();
    _sessionStopwatch.stop();

    final result = ChallengeResult(
      config: widget.config,
      score: _score,
      totalQuestions: _outcomes.length,
      bestStreak: _adaptiveTracker.bestStreak,
      finalAdaptiveLevel: _adaptiveTracker.level,
      elapsed: _sessionStopwatch.elapsed,
      outcomes: List<ChallengeQuestionOutcome>.unmodifiable(_outcomes),
    );

    setState(() {
      _completed = true;
      _result = result;
    });
    widget.onSessionCompleted?.call(result);
  }

  void _restartSession() {
    setState(_initSession);
  }

  Future<void> _handleBackPressed() async {
    if (_completed) {
      Navigator.pop(context, _result);
      return;
    }
    if (_questions.isEmpty) {
      Navigator.pop(context);
      return;
    }

    final wasTimerRunning = _countdownTimer != null;
    _cancelCountdownTimer();
    _sessionStopwatch.stop();

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Leave challenge?',
            style: TextStyle(
              color: AppColors.dark,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: const Text(
            "Your progress in this session won't be counted.",
            style: TextStyle(color: AppColors.dark, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.white,
                minimumSize: const Size(96, 42),
              ),
              child: const Text('Leave'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (shouldLeave == true) {
      Navigator.pop(context);
    } else {
      _sessionStopwatch.start();
      if (wasTimerRunning && _timerEnabled && !_answered && !_completed) {
        _startCountdownIfNeeded(resetSeconds: false);
      }
    }
  }

  ChallengeQuestion get _currentQuestion => _questions[_currentIndex];

  bool get _isLastQuestion {
    if (widget.config.mode == ChallengeMode.quickPractice) {
      return _currentIndex + 1 >= _totalPlannedQuestions;
    }
    return _currentIndex + 1 >= _questions.length;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackPressed();
        }
      },
      child: Scaffold(
        backgroundColor:
            _completed ? AppColors.background : AppColors.quizPurpleTop,
        appBar: AppBar(
          backgroundColor:
              _completed ? AppColors.primary : AppColors.quizPurpleTop,
          foregroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _handleBackPressed,
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.config.mode.title,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.config.form.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (!_completed && _questions.isNotEmpty)
              IconButton(
                tooltip: _timerEnabled ? 'Turn timer off' : 'Turn timer on',
                onPressed: _toggleTimer,
                icon: Icon(
                  _timerEnabled
                      ? Icons.timer_rounded
                      : Icons.timer_outlined,
                ),
              ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_completed && _result != null) {
      return ChallengeResultView(
        result: _result!,
        onTryAgain: _restartSession,
        onBackToChallenges: () => Navigator.pop(context, _result),
      );
    }

    if (_questions.isEmpty) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.quiz_outlined,
                    size: 52,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No questions available',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'There are currently no questions matching ${widget.config.form.label}'
                    '${widget.config.topic != null ? ' • ${widget.config.topic!.title}' : ''}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Back to Challenges'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _buildGameplayBody();
  }

  Widget _buildGameplayBody() {
    final question = _currentQuestion;
    final totalCount = _totalPlannedQuestions > 0
        ? _totalPlannedQuestions
        : _questions.length;
    final progress = (_currentIndex + 1) / totalCount;

    return Stack(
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderStats(question, totalCount, progress),
                if (_bannerMessage != null) ...[
                  const SizedBox(height: 12),
                  _buildFeedbackBanner(_bannerMessage!, _bannerIsPositive),
                ],
                const SizedBox(height: 16),
                QuizShakeContainer(
                  shakeTick: _wrongShakeTick,
                  child: _buildQuestionCard(question),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _answered ? null : _toggleHint,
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
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                    label: Text(_showHint ? 'Hide hint' : 'Show hint'),
                  ),
                ),
                if (_showHint && !_answered) ...[
                  const SizedBox(height: 10),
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
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ...List.generate(question.options.length, (index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == question.options.length - 1 ? 0 : 10,
                    ),
                    child: QuizAnswerOptionTile(
                      index: index,
                      label: question.options[index],
                      answered: _answered,
                      isSelected: index == _selectedIndex,
                      isCorrect: index == question.correctIndex,
                      onTap: () => _selectAnswer(index),
                    ),
                  );
                }),
                if (_answered) ...[
                  const SizedBox(height: 16),
                  _buildAnswerOutcomeCard(question),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _nextQuestion,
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
                      _isLastQuestion ? 'View Results' : 'Next Question',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: QuizFeedbackBurstOverlay(
            effectTick: _effectTick,
            isCorrect: _lastAnswerCorrect,
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderStats(
    ChallengeQuestion question,
    int totalCount,
    double progress,
  ) {
    final streak = _adaptiveTracker.currentStreak;
    final difficultyColor = _difficultyColor(question.difficulty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizProgressBar(value: progress.clamp(0.0, 1.0), height: 10),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'Question ${_currentIndex + 1} of $totalCount',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
                color: AppColors.white,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatPill(
                  label: 'Score: $_score',
                  backgroundColor: AppColors.white.withValues(alpha: 0.16),
                  textColor: AppColors.white,
                ),
                _StatPill(
                  icon: streak > 0
                      ? Icons.local_fire_department_rounded
                      : Icons.bolt_rounded,
                  iconColor: AppColors.quizYellow,
                  label: 'Streak: $streak',
                  backgroundColor: streak > 0
                      ? AppColors.quizYellow.withValues(alpha: 0.24)
                      : AppColors.white.withValues(alpha: 0.16),
                  textColor: AppColors.white,
                ),
                if (_timerEnabled) _buildCountdownPill(),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _StatPill(
              label: question.topic.title,
              backgroundColor: AppColors.white.withValues(alpha: 0.16),
              textColor: AppColors.white,
              borderColor: AppColors.white.withValues(alpha: 0.28),
            ),
            _StatPill(
              label:
                  '${difficultyLabel(question.difficulty)} • L${question.difficulty.clamp(1, 3)}',
              backgroundColor: difficultyColor.withValues(alpha: 0.22),
              textColor: AppColors.white,
              borderColor: difficultyColor.withValues(alpha: 0.7),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCountdownPill() {
    final Color color;
    if (_secondsRemaining <= 5) {
      color = AppColors.quizWrong;
    } else if (_secondsRemaining <= 10) {
      color = AppColors.quizYellow;
    } else {
      color = AppColors.quizLime;
    }

    return _StatPill(
      icon: Icons.timer_outlined,
      iconColor: color,
      label: _formatCountdown(_secondsRemaining),
      backgroundColor: AppColors.arcadeBg.withValues(alpha: 0.4),
      textColor: color,
      borderColor: color.withValues(alpha: 0.65),
    );
  }

  Widget _buildFeedbackBanner(String message, bool isPositive) {
    final color = isPositive ? AppColors.quizLime : AppColors.quizYellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.arcadeBg.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Icon(
            isPositive ? Icons.trending_up_rounded : Icons.tune_rounded,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(ChallengeQuestion question) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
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
            'Solve this challenge',
            style: TextStyle(
              color: AppColors.purple.withValues(alpha: 0.8),
              fontWeight: FontWeight.w800,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            question.prompt,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 19.5,
              fontWeight: FontWeight.w900,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerOutcomeCard(ChallengeQuestion question) {
    final isCorrect = !_timedOut && _selectedIndex == question.correctIndex;
    final Color tintColor;
    final String title;

    if (_timedOut) {
      tintColor = AppColors.quizWrong;
      title = "Time's up!";
    } else if (isCorrect) {
      tintColor = AppColors.quizCorrect;
      title = 'Correct! Well done.';
    } else {
      tintColor = AppColors.quizWrong;
      title = 'Not quite. Check the explanation below.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tintColor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _timedOut
                    ? Icons.timer_off_rounded
                    : (isCorrect
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded),
                color: tintColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.explanation,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Color _difficultyColor(int difficulty) {
    switch (difficulty) {
      case 1:
        return AppColors.success;
      case 2:
        return AppColors.warning;
      default:
        return AppColors.error;
    }
  }

  String _formatCountdown(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }
}

class _StatPill extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;

  const _StatPill({
    this.icon,
    this.iconColor,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: iconColor ?? textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}