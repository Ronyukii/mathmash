import 'package:flutter/material.dart';

import '../../data/algebra_exercises.dart';
import '../../models/adaptive_progress.dart';
import '../../services/adaptive_learning_service.dart';
import '../../services/auth/auth_store.dart';
import '../../services/profile_store.dart';
import '../../services/progress_service.dart';
import '../../services/sync/sync_coordinator.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/math_graphics.dart';
import '../exercises/exercise_screen.dart';
import '../lessons/algebra_intro_screen.dart';

class LearningMapScreen extends StatefulWidget {
  const LearningMapScreen({
    super.key,
    this.refreshTick = 0,
  });

  final int refreshTick;

  @override
  State<LearningMapScreen> createState() => _LearningMapScreenState();
}

class _LearningMapScreenState extends State<LearningMapScreen> {
  static const List<_LearningTopic> _topics = [
    _LearningTopic(
      id: 'meet_algebra',
      title: 'Meet Algebra',
      subtitle: 'Discover variables and constants',
      difficulty: 'Beginner',
      symbol: 'x',
      italicSymbol: true,
      tint: AppColors.softTintLavender,
      accent: AppColors.chartElectricPurple,
      lessons: 3,
    ),
    _LearningTopic(
      id: 'algebraic_terms',
      title: 'Algebraic Terms',
      subtitle: 'Understand coefficients and terms',
      difficulty: 'Beginner',
      symbol: '2y',
      italicSymbol: true,
      tint: AppColors.softTintBlue,
      accent: AppColors.chartTeal,
      lessons: 3,
    ),
    _LearningTopic(
      id: 'algebraic_expressions',
      title: 'Algebraic Expressions',
      subtitle: 'Write and evaluate expressions',
      difficulty: 'Intermediate',
      symbol: 'x+y',
      italicSymbol: true,
      tint: AppColors.softTintCoral,
      accent: AppColors.chartOrange,
      lessons: 4,
    ),
    _LearningTopic(
      id: 'simplifying_expressions',
      title: 'Simplifying Expressions',
      subtitle: 'Combine like terms',
      difficulty: 'Intermediate',
      symbol: '∑',
      italicSymbol: false,
      tint: AppColors.softTintMint,
      accent: AppColors.chartGreen,
      lessons: 4,
    ),
    _LearningTopic(
      id: 'linear_equations',
      title: 'Linear Equations',
      subtitle: 'Understand equality and equations',
      difficulty: 'Advanced',
      symbol: 'f(x)',
      italicSymbol: true,
      tint: AppColors.softTintYellow,
      accent: AppColors.purple,
      lessons: 4,
    ),
  ];

  Map<String, AdaptiveProgress> _adaptive = const {};
  Set<String> _completedExerciseIds = const {};
  int _loadEpoch = 0;

  @override
  void initState() {
    super.initState();
    AuthStore.instance.addListener(_onScopeChanged);
    SyncCoordinator.instance.addListener(_onScopeChanged);
    ProfileStore.instance.addListener(_onScopeChanged);
    _loadProgress();
  }

  @override
  void didUpdateWidget(covariant LearningMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadProgress();
    }
  }

  @override
  void dispose() {
    AuthStore.instance.removeListener(_onScopeChanged);
    SyncCoordinator.instance.removeListener(_onScopeChanged);
    ProfileStore.instance.removeListener(_onScopeChanged);
    super.dispose();
  }

  void _onScopeChanged() {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final epoch = ++_loadEpoch;
    try {
      final adaptive = await AdaptiveLearningService.getAllProgress();
      final exercises = await ProgressService.getAllProgress();
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _adaptive = adaptive;
        _completedExerciseIds = exercises.keys.toSet();
      });
    } catch (_) {
      // Fall back to zero progress if storage is unavailable.
    }
  }

  String _exerciseIdForTopic(_LearningTopic topic) {
    return topic.id == 'meet_algebra'
        ? 'algebra_basics'
        : '${topic.id}_exercise';
  }

  bool _isTopicStarted(_LearningTopic topic) {
    final adaptive = _adaptive[topic.id];
    if (adaptive != null && adaptive.totalAnswered > 0) return true;
    return _completedExerciseIds.contains(_exerciseIdForTopic(topic));
  }

  int _starsForTopic(_LearningTopic topic) {
    final adaptive = _adaptive[topic.id];
    final hasCompletedExercise =
        _completedExerciseIds.contains(_exerciseIdForTopic(topic));
    if (adaptive == null || adaptive.totalCorrect == 0) {
      return hasCompletedExercise ? 1 : 0;
    }
    return adaptive.difficultyLevel.clamp(1, 3);
  }

  @override
  Widget build(BuildContext context) {
    final startedCount = _topics.where(_isTopicStarted).length;
    final totalStars = _topics.fold<int>(0, (sum, t) => sum + _starsForTopic(t));

    return ColoredBox(
      color: AppColors.lavenderBg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
        children: [
          MathPurpleBanner(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LEARNING MAP',
                            style: TextStyle(
                              color: AppColors.quizYellow,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Your journey into algebra starts here!',
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 20,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    MathPillBadge(
                      label: '$totalStars/${_topics.length * 3}',
                      icon: Icons.star_rounded,
                      backgroundColor: AppColors.quizYellow,
                      foregroundColor: AppColors.dark,
                      fontSize: 12,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quest progress',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppColors.white,
                      ),
                    ),
                    Text(
                      '$startedCount / ${_topics.length} topics',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        color: AppColors.quizLime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                MathProgressBar(
                  value: startedCount / _topics.length,
                  height: 10,
                  fillColor: AppColors.quizLime,
                  trackColor: AppColors.white.withValues(alpha: 0.25),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const MathSectionHeader(
            title: 'Your Algebra Journey',
            subtitle: 'Clear each stage to earn stars and level up.',
            badgeText: '5 Stages',
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _topics.length; i++)
            _QuestStageRow(
              topic: _topics[i],
              stageNumber: i + 1,
              isLast: i == _topics.length - 1,
              stars: _starsForTopic(_topics[i]),
              adaptiveLevel: (_adaptive[_topics[i].id]?.totalAnswered ?? 0) > 0
                  ? _adaptive[_topics[i].id]!.difficultyLevel
                  : null,
              onTap: () => _showTopicDetails(context, _topics[i], i + 1),
            ),
        ],
      ),
    );
  }

  Future<void> _showTopicDetails(
    BuildContext context,
    _LearningTopic topic,
    int stageNumber,
  ) async {
    final stars = _starsForTopic(topic);
    final level = _adaptive[topic.id]?.difficultyLevel ?? 1;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    MathSymbolBadge(
                      symbol: topic.symbol,
                      italic: topic.italicSymbol,
                      backgroundColor: topic.tint,
                      textColor: topic.accent,
                      size: 56,
                      fontSize: 19,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              MathPillBadge(
                                label: 'STAGE 0$stageNumber',
                                backgroundColor: AppColors.quizYellow,
                                foregroundColor: AppColors.dark,
                                fontSize: 10.5,
                              ),
                              MathPillBadge(
                                label: topic.difficulty,
                                backgroundColor: topic.tint,
                                foregroundColor: topic.accent,
                                fontSize: 10.5,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            topic.title,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: AppColors.dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  topic.subtitle,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softTintLavender,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${topic.lessons} planned lessons • Level $level',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppColors.dark,
                          ),
                        ),
                      ),
                      _StarRow(stars: stars),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ExerciseScreen(
                            title: topic.id == 'meet_algebra'
                                ? 'Algebra Basics'
                                : topic.title,
                            topic: topic.title,
                            exerciseId: topic.id == 'meet_algebra'
                                ? 'algebra_basics'
                                : '${topic.id}_exercise',
                            topicId: topic.id,
                            questions: algebraBasicsQuestions,
                          ),
                        ),
                      );
                      if (mounted) {
                        _loadProgress();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lavenderHeaderMid,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Explore Topic'),
                  ),
                ),
                if (topic.id == 'meet_algebra') ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AlgebraIntroScreen(),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.lavenderHeaderMid,
                          width: 1.6,
                        ),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const Text('Start Intro Lesson'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuestStageRow extends StatelessWidget {
  const _QuestStageRow({
    required this.topic,
    required this.stageNumber,
    required this.isLast,
    required this.stars,
    required this.adaptiveLevel,
    required this.onTap,
  });

  final _LearningTopic topic;
  final int stageNumber;
  final bool isLast;
  final int stars;
  final int? adaptiveLevel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completed = stars > 0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: completed
                        ? AppColors.success
                        : AppColors.lavenderHeaderMid,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.lavenderHeaderMid
                            .withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: completed
                      ? const Icon(
                          Icons.check_rounded,
                          size: 19,
                          color: AppColors.white,
                        )
                      : Text(
                          '$stageNumber',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AppColors.white,
                          ),
                        ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: completed
                            ? AppColors.success
                            : AppColors.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: MathLightCard(
                onTap: onTap,
                borderRadius: 20,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    MathSymbolBadge(
                      symbol: topic.symbol,
                      italic: topic.italicSymbol,
                      backgroundColor: topic.tint,
                      textColor: topic.accent,
                      size: 46,
                      fontSize: 15,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'STAGE 0$stageNumber • ${topic.difficulty.toUpperCase()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: topic.accent,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              _StarRow(stars: stars, size: 14),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            topic.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.dark,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            topic.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              MathPillBadge(
                                label: '${topic.lessons} lessons',
                                backgroundColor: AppColors.softTintBlue,
                                foregroundColor: AppColors.mutedText,
                                fontSize: 10,
                              ),
                              MathPillBadge(
                                label: adaptiveLevel != null
                                    ? 'LVL $adaptiveLevel'
                                    : 'PLAY',
                                backgroundColor: adaptiveLevel != null
                                    ? AppColors.softTintMint
                                    : AppColors.quizYellow,
                                foregroundColor: adaptiveLevel != null
                                    ? const Color(0xFF1A7A49)
                                    : AppColors.dark,
                                fontSize: 10,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({
    required this.stars,
    this.size = 16,
  });

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_border_rounded,
            size: size,
            color: i < stars ? AppColors.warning : AppColors.cardBorder,
          ),
      ],
    );
  }
}

class _LearningTopic {
  const _LearningTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.difficulty,
    required this.symbol,
    required this.italicSymbol,
    required this.tint,
    required this.accent,
    required this.lessons,
  });

  final String id;
  final String title;
  final String subtitle;
  final String difficulty;
  final String symbol;
  final bool italicSymbol;
  final Color tint;
  final Color accent;
  final int lessons;
}
