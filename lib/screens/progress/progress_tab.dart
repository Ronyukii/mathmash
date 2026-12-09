import 'package:flutter/material.dart';

import '../../models/adaptive_progress.dart';
import '../../models/challenge_models.dart';
import '../../models/exercise_progress.dart';
import '../../services/adaptive_learning_service.dart';
import '../../services/challenge_session_store.dart';
import '../../services/progress_service.dart';
import '../../services/profile_store.dart';
import '../../theme/app_colors.dart';

class _TopicMeta {
  final ChallengeTopic enumTopic;
  final String id;
  final String title;
  final String levelTag;

  const _TopicMeta({
    required this.enumTopic,
    required this.id,
    required this.title,
    required this.levelTag,
  });
}

const List<_TopicMeta> _kAlgebraTopics = <_TopicMeta>[
  _TopicMeta(
    enumTopic: ChallengeTopic.meetAlgebra,
    id: 'meet_algebra',
    title: 'Meet Algebra',
    levelTag: 'Beginner',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.algebraicTerms,
    id: 'algebraic_terms',
    title: 'Algebraic Terms',
    levelTag: 'Beginner',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.algebraicExpressions,
    id: 'algebraic_expressions',
    title: 'Algebraic Expressions',
    levelTag: 'Intermediate',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.simplifyingExpressions,
    id: 'simplifying_expressions',
    title: 'Simplifying Expressions',
    levelTag: 'Intermediate',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.linearEquations,
    id: 'linear_equations',
    title: 'Linear Equations',
    levelTag: 'Advanced',
  ),
];

class _TopicSnapshot {
  final _TopicMeta meta;
  final AdaptiveProgress adaptive;
  final ChallengeModeStats challengeStats;
  final int matchingExerciseCount;
  final double? matchingExerciseAccuracy;

  const _TopicSnapshot({
    required this.meta,
    required this.adaptive,
    required this.challengeStats,
    required this.matchingExerciseCount,
    required this.matchingExerciseAccuracy,
  });

  double get combinedAccuracy {
    int correct = adaptive.totalCorrect;
    int total = adaptive.totalAnswered;

    if (challengeStats.hasPlayed && challengeStats.bestTotal > 0) {
      correct += challengeStats.bestScore;
      total += challengeStats.bestTotal;
    }

    if (total <= 0 && matchingExerciseAccuracy != null) {
      return matchingExerciseAccuracy!;
    }
    if (total <= 0) return 0;
    return (correct / total) * 100;
  }

  bool get hasActivity =>
      adaptive.totalAnswered > 0 ||
      challengeStats.hasPlayed ||
      matchingExerciseCount > 0;
}

class ProgressTab extends StatefulWidget {
  const ProgressTab({
    super.key,
    this.challengeStore,
    this.profileStore,
    this.refreshTick = 0,
  });

  final ChallengeSessionStore? challengeStore;
  final ProfileStore? profileStore;
  final int refreshTick;

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  bool _isLoading = true;
  Map<String, ExerciseProgress> _exercises = const <String, ExerciseProgress>{};
  Map<String, AdaptiveProgress> _adaptive = const <String, AdaptiveProgress>{};

  ChallengeSessionStore get _challengeStore =>
      widget.challengeStore ?? ChallengeSessionStore.instance;

  ProfileStore get _profileStore =>
      widget.profileStore ?? ProfileStore.instance;

  @override
  void initState() {
    super.initState();
    _challengeStore.addListener(_onStoreChanged);
    _profileStore.addListener(_onStoreChanged);
    _reloadProgress();
  }

  @override
  void didUpdateWidget(covariant ProgressTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldChallenge = oldWidget.challengeStore ?? ChallengeSessionStore.instance;
    if (oldChallenge != _challengeStore) {
      oldChallenge.removeListener(_onStoreChanged);
      _challengeStore.addListener(_onStoreChanged);
    }
    final oldProfile = oldWidget.profileStore ?? ProfileStore.instance;
    if (oldProfile != _profileStore) {
      oldProfile.removeListener(_onStoreChanged);
      _profileStore.addListener(_onStoreChanged);
    }
    if (oldWidget.refreshTick != widget.refreshTick) {
      _reloadProgress();
    }
  }

  @override
  void dispose() {
    _challengeStore.removeListener(_onStoreChanged);
    _profileStore.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _reloadProgress() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final exercises = await ProgressService.getAllProgress();
      final adaptive = await AdaptiveLearningService.getAllProgress();
      if (!mounted) return;
      setState(() {
        _exercises = exercises;
        _adaptive = adaptive;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<_TopicSnapshot> _buildTopicSnapshots(SchoolForm activeForm) {
    final exerciseEntries = _exercises.entries.toList();

    return _kAlgebraTopics.map((meta) {
      final savedAdaptive = _adaptive[meta.id];
      final adaptive = savedAdaptive ??
          AdaptiveProgress(
            topicId: meta.id,
            difficultyLevel: 1,
            correctStreak: 0,
            incorrectStreak: 0,
            totalCorrect: 0,
            totalAnswered: 0,
          );

      final challengeStats = _challengeStore.statsForTopic(
        activeForm,
        meta.enumTopic,
      );

      final matching = exerciseEntries
          .where(
            (e) =>
                e.key.toLowerCase().contains(meta.id) ||
                e.key.toLowerCase().contains(meta.enumTopic.name.toLowerCase()),
          )
          .map((e) => e.value)
          .toList();

      double? avgAcc;
      if (matching.isNotEmpty) {
        double sum = 0;
        int valid = 0;
        for (final item in matching) {
          if (item.totalQuestions > 0) {
            sum += (item.bestScore / item.totalQuestions) * 100;
            valid += 1;
          }
        }
        if (valid > 0) {
          avgAcc = sum / valid;
        }
      }

      return _TopicSnapshot(
        meta: meta,
        adaptive: adaptive,
        challengeStats: challengeStats,
        matchingExerciseCount: matching.length,
        matchingExerciseAccuracy: avgAcc,
      );
    }).toList();
  }

  List<String> _buildRecommendations(List<_TopicSnapshot> topics) {
    final tips = <String>[];

    final activeTopics = topics.where((t) => t.hasActivity).toList();
    if (activeTopics.isEmpty) {
      tips.add(
        'Start with Meet Algebra or Algebraic Terms to build your baseline accuracy and unlock adaptive levels.',
      );
      tips.add(
        'Try a 5-question Quick Practice session in Challenges to test your speed without a timer.',
      );
      return tips;
    }

    // Find lowest accuracy topic with attempts
    final practiced = activeTopics
        .where(
          (t) =>
              t.adaptive.totalAnswered > 0 || t.challengeStats.hasPlayed,
        )
        .toList()
      ..sort((a, b) => a.combinedAccuracy.compareTo(b.combinedAccuracy));

    if (practiced.isNotEmpty && practiced.first.combinedAccuracy < 75) {
      final weakest = practiced.first;
      tips.add(
        'Focus on ${weakest.meta.title} (${weakest.combinedAccuracy.round()}% accuracy) with hints enabled before moving up.',
      );
    }

    // Check streak near level-up (adaptive rule: 3 unhinted correct -> level up)
    for (final t in topics) {
      if (t.adaptive.difficultyLevel < 3 && t.adaptive.correctStreak >= 2) {
        tips.add(
          '${t.meta.title} is at a ${t.adaptive.correctStreak}-answer streak—one more unhinted correct answer can level it up!',
        );
        break;
      }
    }

    // Check unstarted topics
    final unstarted = topics.where((t) => !t.hasActivity).toList();
    if (unstarted.isNotEmpty && tips.length < 2) {
      tips.add(
        'Explore ${unstarted.first.meta.title} (${unstarted.first.meta.levelTag}) next to cover all 5 Form 1 algebra topics.',
      );
    }

    if (tips.isEmpty) {
      tips.add(
        'Consistent work across topics—try a Mixed Challenge to test your skills under varied difficulty.',
      );
    }

    return tips.take(2).toList();
  }

  @override
  Widget build(BuildContext context) {
    final schoolForm = _profileStore.profile.schoolForm;
    final topics = _buildTopicSnapshots(schoolForm);

    final completedExercises = _exercises.values
        .where((e) => e.attempts > 0 || e.totalQuestions > 0)
        .length;

    int totalCorrect = 0;
    int totalAnswered = 0;
    for (final t in topics) {
      totalCorrect += t.adaptive.totalCorrect;
      totalAnswered += t.adaptive.totalAnswered;
    }

    final overallAccuracy = totalAnswered > 0
        ? ((totalCorrect / totalAnswered) * 100).round()
        : 0;

    final topicsWithActivity = topics.where((t) => t.hasActivity).length;
    final suggestions = _buildRecommendations(topics);

    return RefreshIndicator(
      onRefresh: _reloadProgress,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HeaderCard(
            schoolFormLabel: schoolForm.label,
            topicsActive: topicsWithActivity,
            totalTopics: topics.length,
            onRefresh: _reloadProgress,
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else ...[
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                _StatTile(
                  label: 'Exercise Sets',
                  value: '$completedExercises',
                  subtitle: 'Completed sets',
                  icon: Icons.assignment_turned_in_rounded,
                  accent: AppColors.primary,
                ),
                _StatTile(
                  label: 'Answer Accuracy',
                  value: totalAnswered > 0 ? '$overallAccuracy%' : '—',
                  subtitle: totalAnswered > 0
                      ? '$totalCorrect / $totalAnswered adaptive Qs'
                      : 'No answers yet',
                  icon: Icons.pie_chart_rounded,
                  accent: AppColors.success,
                ),
                _StatTile(
                  label: 'Challenges Done',
                  value: '${_challengeStore.totalSessionsCompleted}',
                  subtitle: '${_challengeStore.history.length} saved runs',
                  icon: Icons.bolt_rounded,
                  accent: AppColors.secondary,
                ),
                _StatTile(
                  label: 'Best Streak',
                  value: '${_challengeStore.bestOverallStreak}',
                  subtitle: 'Challenge streak',
                  icon: Icons.local_fire_department_rounded,
                  accent: const Color(0xFFCB814C),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Recommended Next Steps',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 10),
            ...suggestions.map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SuggestionCard(message: tip),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Algebra Topic Mastery (5 Topics)',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 10),
            ...topics.map(
              (snap) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TopicProgressCard(snapshot: snap),
              ),
            ),
            if (_challengeStore.history.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Recent Challenge Sessions',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 10),
              ..._challengeStore.history.take(5).map(
                    (session) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _RecentChallengeTile(result: session),
                    ),
                  ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.schoolFormLabel,
    required this.topicsActive,
    required this.totalTopics,
    required this.onRefresh,
  });

  final String schoolFormLabel;
  final int topicsActive;
  final int totalTopics;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Learning Progress • $schoolFormLabel',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$topicsActive of $totalTopics Algebra topics active across exercises, adaptive practice, and challenges.',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRefresh,
            tooltip: 'Refresh progress',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.peach),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E1F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black54,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: accent),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.dark,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.black45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.peach.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.peach.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicProgressCard extends StatelessWidget {
  const _TopicProgressCard({required this.snapshot});

  final _TopicSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final adaptive = snapshot.adaptive;
    final level = adaptive.difficultyLevel.clamp(1, 3);
    final levelProgress = level / 3.0;
    final accuracyPct = snapshot.hasActivity
        ? snapshot.combinedAccuracy.round().clamp(0, 100)
        : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E1F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  snapshot.meta.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Lv $level • ${difficultyLabel(level)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: snapshot.hasActivity ? levelProgress : 0,
              minHeight: 8,
              backgroundColor: AppColors.secondary.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                snapshot.hasActivity
                    ? 'Accuracy: $accuracyPct%'
                    : 'Accuracy: —',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54,
                ),
              ),
              Text(
                'Answered: ${adaptive.totalAnswered}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54,
                ),
              ),
              Text(
                'Streak: ${adaptive.correctStreak}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54,
                ),
              ),
              if (snapshot.challengeStats.hasPlayed)
                Text(
                  'Challenge Best: ${snapshot.challengeStats.bestScore}/${snapshot.challengeStats.bestTotal}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2B7A57),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentChallengeTile extends StatelessWidget {
  const _RecentChallengeTile({required this.result});

  final ChallengeResult result;

  @override
  Widget build(BuildContext context) {
    final topicText = result.config.topic?.title ?? 'All Topics';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E1F5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${result.config.mode.title} • ${result.config.form.label}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$topicText • Streak ${result.bestStreak}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${result.score}/${result.totalQuestions} (${result.accuracyPercent}%)',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}