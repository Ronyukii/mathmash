import 'package:material_ui/material_ui.dart';

import '../../models/challenge_models.dart';
import '../../models/user_profile.dart';
import '../../services/challenge_session_store.dart';
import '../../services/profile_store.dart';
import '../../theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.profileStore,
    this.challengeStore,
  });

  final ProfileStore? profileStore;
  final ChallengeSessionStore? challengeStore;

  ProfileStore get _profileStore => profileStore ?? ProfileStore.instance;
  ChallengeSessionStore get _challengeStore =>
      challengeStore ?? ChallengeSessionStore.instance;

  Future<void> _confirmResetProgress(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset learning progress?'),
        content: const Text(
          'This clears your saved exercise scores, adaptive difficulty levels, '
          'and challenge stats on this device. Your profile name and settings '
          'will stay intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await _profileStore.resetAllLearningProgress(
      challengeStore: _challengeStore,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Learning progress has been reset.')),
    );
  }

  Future<void> _confirmResetProfile(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset profile to default?'),
        content: const Text(
          'This resets your display name, avatar, Form level, and app '
          'preferences back to Guest Learner defaults.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await _profileStore.resetProfileToDefaults();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile reset to default settings.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: _profileStore,
        builder: (context, _) {
          final profile = _profileStore.profile;
          final prefs = profile.preferences;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              const _SettingsSectionHeader('LEARNING DEFAULTS'),
              const SizedBox(height: 10),
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Default School Form',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Used as your default syllabus level across MathMash.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final form in SchoolForm.values) ...[
                          Expanded(
                            child: _OptionChip(
                              label: form.label,
                              selected: profile.schoolForm == form,
                              onTap: () => _profileStore.updateProfile(
                                schoolForm: form,
                              ),
                            ),
                          ),
                          if (form != SchoolForm.values.last)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    const Divider(height: 28),
                    const Text(
                      'Daily Practice Goal',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Target number of math questions to answer each day.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final goal in UserProfile.dailyGoalOptions) ...[
                          Expanded(
                            child: _OptionChip(
                              label: '$goal Qs',
                              selected: profile.dailyGoal == goal,
                              onTap: () => _profileStore.updateProfile(
                                dailyGoal: goal,
                              ),
                            ),
                          ),
                          if (goal != UserProfile.dailyGoalOptions.last)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SettingsCard(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      key: const Key('settings_timer_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Challenge timer by default',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.dark,
                        ),
                      ),
                      subtitle: const Text(
                        'Pre-enable countdown timer when setting up a challenge.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: prefs.defaultTimerEnabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) => _profileStore.updatePreferences(
                        defaultTimerEnabled: value,
                      ),
                    ),
                    if (prefs.defaultTimerEnabled) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Default seconds per question',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final sec
                              in AppPreferences.timerDurationOptions) ...[
                            Expanded(
                              child: _OptionChip(
                                label: '${sec}s',
                                selected:
                                    prefs.defaultSecondsPerQuestion == sec,
                                onTap: () => _profileStore.updatePreferences(
                                  defaultSecondsPerQuestion: sec,
                                ),
                              ),
                            ),
                            if (sec != AppPreferences.timerDurationOptions.last)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _SettingsSectionHeader('ACCESSIBILITY'),
              const SizedBox(height: 10),
              _SettingsCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: SwitchListTile(
                  key: const Key('settings_large_text_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Larger text',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.dark,
                    ),
                  ),
                  subtitle: const Text(
                    'Increase text size slightly across MathMash for easier reading.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: prefs.largeTextEnabled,
                  activeThumbColor: AppColors.primary,
                  onChanged: (value) => _profileStore.updatePreferences(
                    largeTextEnabled: value,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const _SettingsSectionHeader('LOCAL DATA & STORAGE'),
              const SizedBox(height: 10),
              _SettingsCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('settings_reset_progress_tile'),
                      leading: const Icon(
                        Icons.restart_alt_rounded,
                        color: AppColors.error,
                      ),
                      title: const Text(
                        'Reset learning progress',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.error,
                        ),
                      ),
                      subtitle: const Text(
                        'Clear saved exercises, adaptive levels, and challenge stats.',
                        style: TextStyle(fontSize: 12),
                      ),
                      onTap: () => _confirmResetProgress(context),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      key: const Key('settings_reset_profile_tile'),
                      leading: const Icon(
                        Icons.person_off_outlined,
                        color: AppColors.dark,
                      ),
                      title: const Text(
                        'Reset profile to default',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      subtitle: const Text(
                        'Restore Guest Learner name, avatar, and default preferences.',
                        style: TextStyle(fontSize: 12),
                      ),
                      onTap: () => _confirmResetProfile(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'All profile settings and learning progress are stored locally on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
        color: AppColors.primary,
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.black12,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.white : AppColors.dark,
          ),
        ),
      ),
    );
  }
}
