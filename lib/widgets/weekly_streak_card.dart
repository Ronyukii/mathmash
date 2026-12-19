import 'package:flutter/material.dart';

import '../services/auth/auth_store.dart';
import '../services/challenge_session_store.dart';
import '../services/profile_store.dart';
import '../services/progress_service.dart';
import '../services/sync/sync_coordinator.dart';
import '../theme/app_colors.dart';
import 'common/math_graphics.dart';

/// Computes consecutive study-day streak ending today (or yesterday if
/// today has no recorded activity yet).
int computeDayStreak(Set<DateTime> activeDates, {DateTime? now}) {
  if (activeDates.isEmpty) return 0;

  final today = _dateOnly(now ?? DateTime.now());
  final normalized = activeDates.map(_dateOnly).toSet();

  DateTime cursor;
  if (normalized.contains(today)) {
    cursor = today;
  } else {
    final yesterday = today.subtract(const Duration(days: 1));
    if (!normalized.contains(yesterday)) return 0;
    cursor = yesterday;
  }

  var streak = 0;
  while (normalized.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// White card displayed inside the Home banner showing the learner's
/// Mon–Sun weekly streak schedule based on completed exercises and challenges.
class WeeklyStreakCard extends StatefulWidget {
  const WeeklyStreakCard({
    super.key,
    this.refreshTick = 0,
    this.challengeStore,
    this.now,
    this.activeDatesOverride,
  });

  final int refreshTick;
  final ChallengeSessionStore? challengeStore;
  final DateTime? now;
  final Set<DateTime>? activeDatesOverride;

  @override
  State<WeeklyStreakCard> createState() => _WeeklyStreakCardState();
}

class _WeeklyStreakCardState extends State<WeeklyStreakCard> {
  Set<DateTime> _exerciseDates = const {};
  int _loadEpoch = 0;

  ChallengeSessionStore get _challengeStore =>
      widget.challengeStore ?? ChallengeSessionStore.instance;

  @override
  void initState() {
    super.initState();
    AuthStore.instance.addListener(_onScopeChanged);
    SyncCoordinator.instance.addListener(_onScopeChanged);
    ProfileStore.instance.addListener(_onScopeChanged);
    _loadExerciseDates();
  }

  @override
  void didUpdateWidget(covariant WeeklyStreakCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick ||
        (oldWidget.activeDatesOverride != widget.activeDatesOverride &&
            widget.activeDatesOverride == null)) {
      _loadExerciseDates();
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
    _loadExerciseDates();
  }

  Future<void> _loadExerciseDates() async {
    if (widget.activeDatesOverride != null) return;
    final epoch = ++_loadEpoch;

    try {
      final all = await ProgressService.getAllProgress();
      final dates = all.values
          .where((e) => e.attempts > 0 || e.totalQuestions > 0)
          .map((e) => _dateOnly(e.lastCompleted))
          .toSet();
      if (!mounted || epoch != _loadEpoch) return;
      setState(() => _exerciseDates = dates);
    } catch (_) {
      // Keep empty set if local storage is unavailable.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _challengeStore,
      builder: (context, _) {
        final today = _dateOnly(widget.now ?? DateTime.now());

        final activeDates = widget.activeDatesOverride != null
            ? widget.activeDatesOverride!.map(_dateOnly).toSet()
            : <DateTime>{
                ..._exerciseDates,
                for (final session in _challengeStore.history)
                  _dateOnly(session.completedAt),
              };

        final streakDays = computeDayStreak(activeDates, now: today);
        final completedToday = activeDates.contains(today);

        // Monday of the current week (DateTime.monday == 1)
        final monday = today.subtract(Duration(days: today.weekday - 1));
        const dayLabels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

        final weekCount = List.generate(
          7,
          (i) => monday.add(Duration(days: i)),
        ).where(activeDates.contains).length;

        final statusSubtitle = completedToday
            ? 'Today done • $weekCount/7 days this week'
            : (streakDays > 0
                ? 'Practise today to extend your streak!'
                : 'Complete an exercise or quiz to start!');

        final streakLabel =
            streakDays == 1 ? '1 day' : '$streakDays days';

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Weekly Streak',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.dark,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  MathPillBadge(
                    label: streakLabel,
                    icon: Icons.local_fire_department_rounded,
                    backgroundColor: streakDays > 0
                        ? AppColors.softTintCoral
                        : AppColors.softTintLavender,
                    foregroundColor: streakDays > 0
                        ? AppColors.chartOrange
                        : AppColors.primary,
                    fontSize: 11.5,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: _DaySlot(
                        label: dayLabels[i],
                        date: monday.add(Duration(days: i)),
                        today: today,
                        completed: activeDates.contains(
                          monday.add(Duration(days: i)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DaySlot extends StatelessWidget {
  const _DaySlot({
    required this.label,
    required this.date,
    required this.today,
    required this.completed,
  });

  final String label;
  final DateTime date;
  final DateTime today;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final isToday = date == today;
    final isPast = date.isBefore(today);

    Color circleBg;
    Border? border;
    Widget inner;

    if (completed) {
      circleBg = isToday
          ? AppColors.chartOrange
          : AppColors.chartElectricPurple;
      border = isToday
          ? Border.all(color: AppColors.quizYellow, width: 2)
          : null;
      inner = Icon(
        isToday ? Icons.local_fire_department_rounded : Icons.check_rounded,
        size: 16,
        color: AppColors.white,
      );
    } else if (isToday) {
      circleBg = AppColors.softTintLavender;
      border = Border.all(color: AppColors.chartElectricPurple, width: 2);
      inner = const Icon(
        Icons.local_fire_department_outlined,
        size: 15,
        color: AppColors.chartElectricPurple,
      );
    } else if (isPast) {
      circleBg = AppColors.lavenderBg;
      border = Border.all(color: AppColors.cardBorder, width: 1.2);
      inner = Container(
        width: 6,
        height: 2,
        decoration: BoxDecoration(
          color: AppColors.mutedText.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(2),
        ),
      );
    } else {
      circleBg = AppColors.white;
      border = Border.all(color: AppColors.cardBorder, width: 1.4);
      inner = const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isToday ? FontWeight.w900 : FontWeight.w700,
            color: isToday ? AppColors.primary : AppColors.mutedText,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: circleBg,
            shape: BoxShape.circle,
            border: border,
          ),
          child: inner,
        ),
      ],
    );
  }
}
