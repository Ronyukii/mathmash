import 'package:flutter/material.dart';

import '../../models/challenge_models.dart';
import '../../models/user_profile.dart';
import '../../services/adaptive_learning_service.dart';
import '../../services/auth/auth_store.dart';
import '../../services/challenge_session_store.dart';
import '../../services/profile_store.dart';
import '../../services/progress_service.dart';
import '../../services/sync/sync_coordinator.dart';
import '../../theme/app_colors.dart';
import '../auth/sign_in_screen.dart';
import '../auth/welcome_screen.dart';
import 'edit_profile_sheet.dart';
import 'settings_screen.dart';

class ProfileLearningStats {
  final int exercisesCompleted;
  final double averageAccuracyPercent;
  final int highestAdaptiveLevel;

  const ProfileLearningStats({
    this.exercisesCompleted = 0,
    this.averageAccuracyPercent = 0,
    this.highestAdaptiveLevel = 1,
  });
}

typedef ProfileStatsLoader = Future<ProfileLearningStats> Function();

class ProfileTab extends StatefulWidget {
  const ProfileTab({
    super.key,
    this.profileStore,
    this.challengeStore,
    this.authStore,
    this.syncCoordinator,
    this.statsLoader,
    this.refreshTick = 0,
  });

  final ProfileStore? profileStore;
  final ChallengeSessionStore? challengeStore;
  final AuthStore? authStore;
  final SyncCoordinator? syncCoordinator;
  final ProfileStatsLoader? statsLoader;
  final int refreshTick;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  ProfileLearningStats _stats = const ProfileLearningStats();

  ProfileStore get _profileStore =>
      widget.profileStore ?? ProfileStore.instance;

  ChallengeSessionStore get _challengeStore =>
      widget.challengeStore ?? ChallengeSessionStore.instance;

  AuthStore get _authStore => widget.authStore ?? AuthStore.instance;

  SyncCoordinator get _syncCoordinator =>
      widget.syncCoordinator ?? SyncCoordinator.instance;

  @override
  void initState() {
    super.initState();
    _authStore.addListener(_onStoreChanged);
    _profileStore.addListener(_onStoreChanged);
    _challengeStore.addListener(_onStoreChanged);
    _refreshStats();
  }

  @override
  void didUpdateWidget(covariant ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldAuth = oldWidget.authStore ?? AuthStore.instance;
    final oldProfile = oldWidget.profileStore ?? ProfileStore.instance;
    final oldChallenge =
        oldWidget.challengeStore ?? ChallengeSessionStore.instance;
    if (oldAuth != _authStore) {
      oldAuth.removeListener(_onStoreChanged);
      _authStore.addListener(_onStoreChanged);
    }
    if (oldProfile != _profileStore) {
      oldProfile.removeListener(_onStoreChanged);
      _profileStore.addListener(_onStoreChanged);
    }
    if (oldChallenge != _challengeStore) {
      oldChallenge.removeListener(_onStoreChanged);
      _challengeStore.addListener(_onStoreChanged);
    }
    if (oldWidget.refreshTick != widget.refreshTick) {
      _refreshStats();
    }
  }

  @override
  void dispose() {
    _authStore.removeListener(_onStoreChanged);
    _profileStore.removeListener(_onStoreChanged);
    _challengeStore.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    _refreshStats();
  }

  Future<void> _refreshStats() async {
    final loaded = await _loadStats();
    if (!mounted) return;
    setState(() => _stats = loaded);
  }

  Future<ProfileLearningStats> _loadStats() async {
    if (widget.statsLoader != null) {
      try {
        return await widget.statsLoader!();
      } catch (_) {
        return const ProfileLearningStats();
      }
    }

    int exercisesCompleted = 0;
    double avgAccuracy = 0;
    int highestLevel = 1;

    try {
      exercisesCompleted = await ProgressService.getCompletedExerciseCount();
      avgAccuracy = (await ProgressService.getAverageAccuracy()) * 100;
    } catch (_) {
      // Fall back to zero if local storage is unavailable.
    }

    try {
      final adaptive = await AdaptiveLearningService.getAllProgress();
      for (final entry in adaptive.values) {
        if (entry.difficultyLevel > highestLevel) {
          highestLevel = entry.difficultyLevel;
        }
      }
    } catch (_) {
      // Keep default level 1.
    }

    return ProfileLearningStats(
      exercisesCompleted: exercisesCompleted,
      averageAccuracyPercent: avgAccuracy,
      highestAdaptiveLevel: highestLevel,
    );
  }

  Future<void> _openEditProfile() async {
    final saved = await showEditProfileSheet(
      context: context,
      store: _profileStore,
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    }
  }

  Future<void> _openSettings() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          profileStore: _profileStore,
          challengeStore: _challengeStore,
        ),
      ),
    );
    if (mounted) {
      _refreshStats();
    }
  }

  void _showHowItWorks() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => const _HowMathMashWorksSheet(),
    );
  }

  Future<void> _confirmLogOff() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log off MathMash?'),
        content: const Text(
          'You will return to the welcome screen. Your profile and learning '
          'progress will stay saved on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirm_log_off_button'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Log Off'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _confirmSignOutAndSwitch() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out & switch account?'),
        content: const Text(
          'Your account progress is synced separately from Guest Mode. '
          'Signing out returns you to the welcome screen to sign in with '
          'another account or continue as a guest.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirm_sign_out_button'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _authStore.signOut();
    if (!mounted) return;

    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _handleManualSync() async {
    if (_syncCoordinator.isSyncing || !_authStore.isAuthenticated) return;

    final ok = await _syncCoordinator.syncCurrentUserProgress(
      email: _authStore.currentUser?.email,
      includeLocalGuestData: true,
    );
    if (!mounted) return;

    await _refreshStats();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Local progress synced to your account and cloud.'
              : (_syncCoordinator.lastError ??
                  'Unable to sync right now. Local progress is safe.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _authStore,
        _profileStore,
        _challengeStore,
        _syncCoordinator,
      ]),
      builder: (context, _) {
        final profile = _profileStore.profile;
        final isAuthenticated = _authStore.isAuthenticated;
        final authUser = _authStore.currentUser;
        final heroDisplayName = isAuthenticated && authUser != null
            ? (!profile.isDefaultName
                ? profile.displayName
                : (authUser.displayName?.trim().isNotEmpty == true
                    ? authUser.displayName!.trim()
                    : authUser.email))
            : profile.displayName;
        final challengesCompleted = _challengeStore.totalSessionsCompleted;
        final bestStreak = _challengeStore.bestOverallStreak;
        final totalActivities = _stats.exercisesCompleted + challengesCompleted;
        final rank = LearnerRank.fromActivityCount(totalActivities);
        final badges = LearnerBadge.evaluate(
          exercisesCompleted: _stats.exercisesCompleted,
          challengesCompleted: challengesCompleted,
          bestStreak: bestStreak,
          averageAccuracyPercent: _stats.averageAccuracyPercent,
          highestAdaptiveLevel: _stats.highestAdaptiveLevel,
        );
        final unlockedCount = badges.where((b) => b.unlocked).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            _ProfileHeroCard(
              profile: profile,
              displayName: heroDisplayName,
              email: isAuthenticated ? authUser?.email : null,
              isAuthenticated: isAuthenticated,
              rank: rank,
              totalActivities: totalActivities,
              onEditTap: _openEditProfile,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _MiniStatCard(
                    icon: Icons.assignment_turned_in_rounded,
                    label: 'Exercises',
                    value: '${_stats.exercisesCompleted}',
                    tint: const Color(0xFFEAE8FF),
                    iconColor: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStatCard(
                    icon: Icons.bolt_rounded,
                    label: 'Challenges',
                    value: '$challengesCompleted',
                    tint: const Color(0xFFFFEBDD),
                    iconColor: const Color(0xFFCB814C),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStatCard(
                    icon: Icons.local_fire_department_rounded,
                    label: 'Best streak',
                    value: '$bestStreak',
                    tint: const Color(0xFFE4EEFF),
                    iconColor: AppColors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _GoalInfoStrip(
              dailyGoal: profile.dailyGoal,
              averageAccuracyPercent: _stats.averageAccuracyPercent,
              adaptiveLevel: _stats.highestAdaptiveLevel,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Achievements',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$unlockedCount / ${badges.length} unlocked',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Earn badges as you practise algebra and complete challenges.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: badges.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final badge = badges[index];
                return _BadgeCard(
                  badge: badge,
                  onTap: () {
                    final status = badge.unlocked ? 'Unlocked' : 'Locked';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${badge.title} ($status): ${badge.description}',
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Account & Preferences',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 10),
            _ProfileActionTile(
              key: const Key('profile_edit_tile'),
              icon: Icons.edit_rounded,
              title: 'Edit profile',
              subtitle:
                  '${profile.schoolForm.label} • Daily goal: ${profile.dailyGoal} questions',
              onTap: _openEditProfile,
            ),
            const SizedBox(height: 10),
            _ProfileActionTile(
              key: const Key('profile_settings_tile'),
              icon: Icons.settings_outlined,
              title: 'Settings',
              subtitle: 'Default Form, timer, larger text, and reset progress.',
              onTap: _openSettings,
            ),
            const SizedBox(height: 10),
            _ProfileActionTile(
              key: const Key('profile_how_it_works_tile'),
              icon: Icons.help_outline_rounded,
              title: 'How MathMash works',
              subtitle: 'Learn about adaptive levels, exercises, and challenges.',
              onTap: _showHowItWorks,
            ),
            const SizedBox(height: 10),
            if (isAuthenticated) ...[
              _ProfileActionTile(
                key: const Key('profile_sync_now_tile'),
                icon: Icons.cloud_sync_rounded,
                title: _syncCoordinator.isSyncing
                    ? 'Syncing Progress...'
                    : 'Sync Progress Now',
                subtitle: _syncCoordinator.isSyncing
                    ? 'Uploading your local data to the cloud...'
                    : (_syncCoordinator.lastSyncedAt != null
                        ? 'Up to date • Tap to manually sync local progress now.'
                        : 'Manually sync your local progress up to the cloud.'),
                onTap: _syncCoordinator.isSyncing ? () {} : _handleManualSync,
              ),
              const SizedBox(height: 10),
            ] else ...[
              _ProfileActionTile(
                key: const Key('profile_sign_in_tile'),
                icon: Icons.login_rounded,
                title: 'Sign In / Create Account',
                subtitle:
                    'Sign in or register to save and sync your progress in the cloud.',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const WelcomeScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
            _ProfileActionTile(
              key: const Key('profile_about_tile'),
              icon: Icons.info_outline_rounded,
              title: 'About MathMash',
              subtitle: 'Form 1 KSSM Modern Mathematics learning companion.',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'MathMash',
                applicationVersion: '1.0.0',
                applicationLegalese:
                    'An interactive e-learning app for Form 1 KSSM Modern Mathematics.',
              ),
            ),
            const SizedBox(height: 18),
            if (!isAuthenticated) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('profile_direct_sign_in_button'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const SignInScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key(
                  isAuthenticated
                      ? 'profile_sign_out_button'
                      : 'profile_log_off_button',
                ),
                onPressed: isAuthenticated
                    ? _confirmSignOutAndSwitch
                    : _confirmLogOff,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(
                    color: AppColors.error.withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                  backgroundColor: AppColors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: Text(
                  isAuthenticated ? 'Sign Out / Switch Account' : 'Log Off',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.profile,
    required this.displayName,
    required this.email,
    required this.isAuthenticated,
    required this.rank,
    required this.totalActivities,
    required this.onEditTap,
  });

  final UserProfile profile;
  final String displayName;
  final String? email;
  final bool isAuthenticated;
  final LearnerRank rank;
  final int totalActivities;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final avatar = profile.avatar;
    final rankProgress = rank.progressFor(totalActivities);
    final nextLabel = rank.nextThreshold == null
        ? 'Max rank'
        : '$totalActivities/${rank.nextThreshold}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.purple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: avatar.backgroundColor,
                child: Icon(avatar.icon, size: 34, color: avatar.iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (isAuthenticated &&
                        email != null &&
                        email!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _HeaderPill(
                          label: profile.schoolForm.label,
                          background: AppColors.peach,
                          foreground: AppColors.dark,
                        ),
                        _HeaderPill(
                          label: isAuthenticated
                              ? 'Cloud Synced'
                              : 'Local Profile',
                          background: isAuthenticated
                              ? AppColors.success.withValues(alpha: 0.28)
                              : AppColors.white.withValues(alpha: 0.16),
                          foreground: AppColors.white,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('profile_hero_edit_button'),
                tooltip: 'Edit profile',
                onPressed: onEditTap,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.white.withValues(alpha: 0.16),
                  foregroundColor: AppColors.white,
                ),
                icon: const Icon(Icons.edit_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'LVL ${rank.level} • ${rank.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      nextLabel,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.85),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LinearProgressIndicator(
                    value: rankProgress,
                    minHeight: 7,
                    backgroundColor: AppColors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.peach,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  rank.subtitle,
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.82),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: tint,
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _GoalInfoStrip extends StatelessWidget {
  const _GoalInfoStrip({
    required this.dailyGoal,
    required this.averageAccuracyPercent,
    required this.adaptiveLevel,
  });

  final int dailyGoal;
  final double averageAccuracyPercent;
  final int adaptiveLevel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StripMetric(label: 'Daily goal', value: '$dailyGoal Qs'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StripMetric(
              label: 'Avg accuracy',
              value: '${averageAccuracyPercent.toStringAsFixed(0)}%',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StripMetric(
              label: 'Adaptive lvl',
              value: 'Level $adaptiveLevel',
            ),
          ),
        ],
      ),
    );
  }
}

class _StripMetric extends StatelessWidget {
  const _StripMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.badge,
    required this.onTap,
  });

  final LearnerBadge badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = badge.unlocked ? badge.color : Colors.black38;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: badge.unlocked
                ? badge.color.withValues(alpha: 0.4)
                : Colors.black12,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: badge.unlocked
                      ? badge.color.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.06),
                  child: Icon(badge.icon, size: 18, color: activeColor),
                ),
                Icon(
                  badge.unlocked
                      ? Icons.check_circle_rounded
                      : Icons.lock_outline_rounded,
                  size: 16,
                  color: badge.unlocked ? AppColors.success : Colors.black26,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: badge.unlocked ? AppColors.dark : Colors.black54,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  badge.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Icon(icon, color: AppColors.secondary, size: 26),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _HowMathMashWorksSheet extends StatelessWidget {
  const _HowMathMashWorksSheet();

  @override
  Widget build(BuildContext context) {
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
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'How MathMash Works',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const _GuideRow(
              icon: Icons.map_rounded,
              title: 'Learning Map',
              description:
                  'Follow Form 1 KSSM algebra topics step by step with guided exercises and hints.',
            ),
            const SizedBox(height: 12),
            const _GuideRow(
              icon: Icons.trending_up_rounded,
              title: 'Adaptive Difficulty (Levels 1–3)',
              description:
                  'Answer streaks without hints level up question difficulty; mistakes ease back to strengthen fundamentals.',
            ),
            const SizedBox(height: 12),
            const _GuideRow(
              icon: Icons.bolt_rounded,
              title: 'Challenge Modes',
              description:
                  'Test yourself with Quick Practice, Topic Challenges, or Mixed Challenges with optional timers.',
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Got it'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: AppColors.secondary.withValues(alpha: 0.14),
          child: Icon(icon, color: AppColors.secondary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
