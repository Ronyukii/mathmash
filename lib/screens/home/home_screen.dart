import 'package:flutter/material.dart';

import '../../models/adaptive_progress.dart';
import '../../models/challenge_models.dart';
import '../../models/user_profile.dart';
import '../../services/adaptive_learning_service.dart';
import '../../services/auth/auth_store.dart';
import '../../services/challenge_session_store.dart';
import '../../services/profile_store.dart';
import '../../services/progress_service.dart';
import '../../services/sync/sync_coordinator.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/dashboard_charts.dart';
import '../../widgets/common/math_graphics.dart';
import '../../widgets/weekly_streak_card.dart';
import '../challenges/challenges_tab.dart';
import '../learning/learning_map_screen.dart';
import '../profile/profile_tab.dart';
import '../progress/progress_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.profileStore,
  });

  final ProfileStore? profileStore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _progressRefreshTick = 0;

  ProfileStore get _profileStore =>
      widget.profileStore ?? ProfileStore.instance;

  @override
  void initState() {
    super.initState();
    if (!_profileStore.isLoaded) {
      _profileStore.load();
    }
  }

  List<Widget> get _pages => [
        _DashboardTab(
          profileStore: _profileStore,
          refreshTick: _progressRefreshTick,
        ),
        LearningMapScreen(refreshTick: _progressRefreshTick),
        ChallengesTab(profileStore: _profileStore),
        ProgressTab(
          profileStore: _profileStore,
          refreshTick: _progressRefreshTick,
        ),
        ProfileTab(
          profileStore: _profileStore,
          refreshTick: _progressRefreshTick,
        ),
      ];

  static const List<String> _titles = [
    'Home',
    'Learning Map',
    'Challenges',
    'My Progress',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lavenderBg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.dark,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: AppColors.cardBorder, width: 1.2),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MathSymbolBadge(
              symbol: 'π',
              backgroundColor: AppColors.softTintLavender,
              textColor: AppColors.primary,
              size: 32,
              fontSize: 17,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                _titles[_selectedIndex],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () =>
                _showInfo('Notifications will be available in a future update.'),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(
            top: BorderSide(color: AppColors.cardBorder, width: 1.2),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: AppColors.softTintLavender,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.mutedText,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected ? AppColors.primary : AppColors.mutedText,
                size: 23,
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              if (index == _selectedIndex) return;
              setState(() {
                _selectedIndex = index;
                _progressRefreshTick++;
              });
            },
            elevation: 0,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'Learn',
              ),
              NavigationDestination(
                icon: Icon(Icons.bolt_outlined),
                selectedIcon: Icon(Icons.bolt_rounded),
                label: 'Challenge',
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights_rounded),
                label: 'Progress',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectTabIndex(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
      _progressRefreshTick++;
    });
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _DashboardTab extends StatefulWidget {
  const _DashboardTab({
    required this.profileStore,
    required this.refreshTick,
  });

  final ProfileStore profileStore;
  final int refreshTick;

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  int _completedExercises = 0;
  double _averageAccuracyPercent = 0;
  Map<String, AdaptiveProgress> _adaptiveMap = const {};
  int _loadEpoch = 0;

  @override
  void initState() {
    super.initState();
    widget.profileStore.addListener(_onScopeOrProfileChanged);
    AuthStore.instance.addListener(_onScopeOrProfileChanged);
    SyncCoordinator.instance.addListener(_onScopeOrProfileChanged);
    _loadDashboardData();
  }

  @override
  void didUpdateWidget(covariant _DashboardTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileStore != widget.profileStore) {
      oldWidget.profileStore.removeListener(_onScopeOrProfileChanged);
      widget.profileStore.addListener(_onScopeOrProfileChanged);
      _loadDashboardData();
    }
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadDashboardData();
    }
  }

  @override
  void dispose() {
    widget.profileStore.removeListener(_onScopeOrProfileChanged);
    AuthStore.instance.removeListener(_onScopeOrProfileChanged);
    SyncCoordinator.instance.removeListener(_onScopeOrProfileChanged);
    super.dispose();
  }

  void _onScopeOrProfileChanged() {
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final epoch = ++_loadEpoch;
    int completed = 0;
    double avgAcc = 0;
    Map<String, AdaptiveProgress> adaptive = const {};

    try {
      completed = await ProgressService.getCompletedExerciseCount();
      avgAcc = (await ProgressService.getAverageAccuracy()) * 100;
    } catch (_) {
      // Keep defaults when local storage is unavailable.
    }

    try {
      adaptive = await AdaptiveLearningService.getAllProgress();
    } catch (_) {
      // Keep empty adaptive map.
    }

    if (!mounted || epoch != _loadEpoch) return;
    setState(() {
      _completedExercises = completed;
      _averageAccuracyPercent = avgAcc;
      _adaptiveMap = adaptive;
    });
  }

  static void _selectTab(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<_HomeScreenState>();
    state?._selectTabIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.profileStore,
        ChallengeSessionStore.instance,
      ]),
      builder: (context, _) {
        final profile = widget.profileStore.profile;
        final challengeStore = ChallengeSessionStore.instance;
        final challengesDone = challengeStore.totalSessionsCompleted;
        final bestStreak = challengeStore.bestOverallStreak;
        final totalActivities = _completedExercises + challengesDone;
        final rank = LearnerRank.fromActivityCount(totalActivities);

        final topicSpecs = [
          ('meet_algebra', 'Meet Algebra', AppColors.chartDeepPurple),
          ('algebraic_terms', 'Algebraic Terms', AppColors.chartElectricPurple),
          ('algebraic_expressions', 'Expressions', AppColors.chartSoftLilac),
          ('simplifying_expressions', 'Simplifying', AppColors.chartGreen),
          ('linear_equations', 'Linear Equations', AppColors.chartOrange),
        ];

        final activeTopics = _adaptiveMap.values
            .where((entry) => entry.totalAnswered > 0)
            .length;

        final topicBars = topicSpecs.map((spec) {
          final entry = _adaptiveMap[spec.$1];
          final level = entry?.difficultyLevel ?? 1;
          final answered = entry?.totalAnswered ?? 0;
          final ratio = answered > 0 ? (level / 3.0).clamp(0.3, 1.0) : 0.22;
          return DashboardTopicBarItem(
            label: spec.$2,
            progress: ratio,
            trailingLabel: answered > 0 ? 'Lv $level' : 'Start',
            color: spec.$3,
          );
        }).toList();

        final totalAdaptiveAnswered = _adaptiveMap.values
            .fold<int>(0, (sum, entry) => sum + entry.totalAnswered);
        final totalAdaptiveCorrect = _adaptiveMap.values
            .fold<int>(0, (sum, entry) => sum + entry.totalCorrect);

        final displayAccuracy = totalAdaptiveAnswered > 0
            ? ((totalAdaptiveCorrect / totalAdaptiveAnswered) * 100).round()
            : _averageAccuracyPercent.round();

        final maxBar = [
          _completedExercises,
          challengesDone,
          bestStreak,
          activeTopics,
          1,
        ].reduce((a, b) => a > b ? a : b);

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            // Soft purple greeting card (Picture 2 + Math symbols)
            MathPurpleBanner(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                MathPillBadge(
                                  label: 'HELLO, ${profile.greetingName}!',
                                  backgroundColor:
                                      AppColors.white.withValues(alpha: 0.22),
                                  foregroundColor: AppColors.white,
                                  fontSize: 10.5,
                                ),
                                MathPillBadge(
                                  label: 'LVL ${rank.level} • ${rank.title}',
                                  backgroundColor: AppColors.quizYellow,
                                  foregroundColor: AppColors.dark,
                                  fontSize: 10.5,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Ready to mash\nsome maths?',
                              style: TextStyle(
                                color: AppColors.white,
                                fontSize: 23,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${profile.schoolForm.label} • Small steps make big discoveries.',
                              style: TextStyle(
                                color: AppColors.white.withValues(alpha: 0.9),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _PlayerAvatarChip(
                        avatar: profile.avatar,
                        onTap: () => _selectTab(context, 4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  WeeklyStreakCard(refreshTick: widget.refreshTick),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Picture 5: Semi-circular gauge + horizontal topic bars
            DashboardArcGaugeCard(
              title: 'Algebra Mastery',
              formLabel: profile.schoolForm.label,
              accuracyPercent: displayAccuracy,
              activeTopics: activeTopics,
              totalTopics: 5,
              topicBars: topicBars,
            ),
            const SizedBox(height: 16),

            // Picture 5: Lavender-peach gradient highlight card with mini bar chart
            DashboardGradientHighlightCard(
              headlineValue: '$totalActivities Activities',
              title: rank.title,
              subtitle:
                  'Daily goal: ${profile.dailyGoal} Qs • Best streak: $bestStreak',
              barValues: [
                (_completedExercises / maxBar).clamp(0.2, 1.0),
                (challengesDone / maxBar).clamp(0.2, 1.0),
                (bestStreak / maxBar).clamp(0.2, 1.0),
                (activeTopics / 5.0).clamp(0.2, 1.0),
              ],
            ),
            const SizedBox(height: 16),

            // Picture 5: Segmented donut mastery breakdown
            DashboardMasteryDonutCard(
              title: 'Skill Breakdown',
              centerValue: '$displayAccuracy%',
              centerLabel: 'Accuracy',
              exercisesCount: _completedExercises,
              challengesCount: challengesDone,
              bestStreak: bestStreak,
              dailyGoal: profile.dailyGoal,
            ),
            const SizedBox(height: 16),

            // Picture 5: "Quick Launch" clean white list card (like Recently Added)
            MathLightCard(
              borderRadius: 24,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Quick Launch',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _selectTab(context, 1),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.softTintLavender,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.north_east_rounded,
                            size: 17,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _QuickLaunchRow(
                    symbol: 'x+y',
                    italic: true,
                    symbolBg: AppColors.softTintLavender,
                    symbolColor: AppColors.primary,
                    title: 'Learning Map',
                    subtitle: '5 Algebra Stages • Form 1 KSSM',
                    trailingLabel: 'Start',
                    onTap: () => _selectTab(context, 1),
                  ),
                  const Divider(height: 18, color: AppColors.cardBorder),
                  _QuickLaunchRow(
                    symbol: '∑',
                    symbolBg: AppColors.softTintYellow,
                    symbolColor: const Color(0xFF9C6900),
                    title: 'Challenge Arena',
                    subtitle: 'Quick, Topic & Mixed Quizzes',
                    trailingLabel: 'Play',
                    onTap: () => _selectTab(context, 2),
                  ),
                  const Divider(height: 18, color: AppColors.cardBorder),
                  _QuickLaunchRow(
                    symbol: 'f(x)',
                    italic: true,
                    symbolBg: AppColors.softTintMint,
                    symbolColor: const Color(0xFF1D7A4D),
                    title: 'Progress & Coach',
                    subtitle: 'Topic mastery & next steps',
                    trailingLabel: 'View',
                    onTap: () => _selectTab(context, 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Picture 5: Focus Topics pill bar (like Trending chips)
            MathLightCard(
              borderRadius: 24,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Algebra Focus',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                          ),
                        ),
                      ),
                      MathPillBadge(
                        label: 'Topics',
                        backgroundColor: AppColors.softTintBlue,
                        foregroundColor: AppColors.primary,
                        fontSize: 11,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FocusTopicChip(
                        symbol: 'x',
                        label: 'Variables',
                        bg: AppColors.chartDeepPurple,
                        onTap: () => _selectTab(context, 1),
                      ),
                      _FocusTopicChip(
                        symbol: '2y',
                        label: 'Terms',
                        bg: AppColors.chartElectricPurple,
                        onTap: () => _selectTab(context, 1),
                      ),
                      _FocusTopicChip(
                        symbol: 'π',
                        label: 'Expressions',
                        bg: AppColors.lavenderHeaderBottom,
                        onTap: () => _selectTab(context, 1),
                      ),
                      _FocusTopicChip(
                        symbol: '∑',
                        label: 'Simplifying',
                        bg: AppColors.chartGreen,
                        onTap: () => _selectTab(context, 1),
                      ),
                      _FocusTopicChip(
                        symbol: '=',
                        label: 'Equations',
                        bg: AppColors.chartTeal,
                        onTap: () => _selectTab(context, 1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlayerAvatarChip extends StatelessWidget {
  const _PlayerAvatarChip({
    required this.avatar,
    required this.onTap,
  });

  final AvatarPreset avatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: avatar.backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.dark.withValues(alpha: 0.16),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(avatar.icon, color: avatar.iconColor, size: 30),
      ),
    );
  }
}

class _QuickLaunchRow extends StatelessWidget {
  const _QuickLaunchRow({
    required this.symbol,
    required this.symbolBg,
    required this.symbolColor,
    required this.title,
    required this.subtitle,
    required this.trailingLabel,
    required this.onTap,
    this.italic = false,
  });

  final String symbol;
  final Color symbolBg;
  final Color symbolColor;
  final String title;
  final String subtitle;
  final String trailingLabel;
  final VoidCallback onTap;
  final bool italic;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            MathSymbolBadge(
              symbol: symbol,
              backgroundColor: symbolBg,
              textColor: symbolColor,
              size: 40,
              fontSize: 13.5,
              italic: italic,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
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
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            MathPillBadge(
              label: trailingLabel,
              backgroundColor: AppColors.softTintLavender,
              foregroundColor: AppColors.primary,
              fontSize: 11.5,
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusTopicChip extends StatelessWidget {
  const _FocusTopicChip({
    required this.symbol,
    required this.label,
    required this.bg,
    required this.onTap,
  });

  final String symbol;
  final String label;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  symbol,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
