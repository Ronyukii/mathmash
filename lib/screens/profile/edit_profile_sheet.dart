import 'package:flutter/material.dart';

import '../../models/challenge_models.dart';
import '../../models/user_profile.dart';
import '../../services/profile_store.dart';
import '../../theme/app_colors.dart';

Future<bool?> showEditProfileSheet({
  required BuildContext context,
  ProfileStore? store,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
    ),
    builder: (_) => EditProfileSheet(store: store ?? ProfileStore.instance),
  );
}

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({
    super.key,
    required this.store,
  });

  final ProfileStore store;

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late final TextEditingController _nameController;
  late String _selectedAvatarId;
  late SchoolForm _selectedForm;
  late int _selectedDailyGoal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.store.profile;
    _nameController = TextEditingController(
      text: profile.isDefaultName ? '' : profile.displayName,
    );
    _selectedAvatarId = profile.avatarId;
    _selectedForm = profile.schoolForm;
    _selectedDailyGoal = profile.dailyGoal;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    var saved = false;
    try {
      await widget.store.updateProfile(
        displayName: _nameController.text,
        avatarId: _selectedAvatarId,
        schoolForm: _selectedForm,
        dailyGoal: _selectedDailyGoal,
      );
      saved = true;
    } finally {
      if (mounted && !saved) {
        setState(() => _saving = false);
      }
    }

    if (!mounted || !saved) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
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
              'Edit Profile',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Personalize your name, avatar, and Form level on this device.',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 20),
            const Text(
              'Display Name',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('edit_profile_name_field'),
              controller: _nameController,
              maxLength: 24,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Guest Learner',
                prefixIcon: Icon(Icons.person_outline_rounded),
                counterText: '',
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Choose Avatar',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final preset in AvatarPreset.presets)
                  _AvatarChoiceTile(
                    preset: preset,
                    selected: _selectedAvatarId == preset.id,
                    onTap: () => setState(() => _selectedAvatarId = preset.id),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'School Form',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final form in SchoolForm.values) ...[
                  Expanded(
                    child: _ChoicePill(
                      label: form.label,
                      selected: _selectedForm == form,
                      onTap: () => setState(() => _selectedForm = form),
                    ),
                  ),
                  if (form != SchoolForm.values.last) const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Daily Practice Goal',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final goal in UserProfile.dailyGoalOptions) ...[
                  Expanded(
                    child: _ChoicePill(
                      label: '$goal Qs',
                      selected: _selectedDailyGoal == goal,
                      onTap: () => setState(() => _selectedDailyGoal = goal),
                    ),
                  ),
                  if (goal != UserProfile.dailyGoalOptions.last)
                    const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              key: const Key('edit_profile_save_button'),
              onPressed: _saving ? null : _save,
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarChoiceTile extends StatelessWidget {
  const _AvatarChoiceTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AvatarPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('avatar_choice_${preset.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondary.withValues(alpha: 0.14)
              : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.secondary : Colors.black12,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: preset.backgroundColor,
              child: Icon(preset.icon, color: preset.iconColor, size: 22),
            ),
            const SizedBox(height: 5),
            Text(
              preset.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.dark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.black12,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.white : AppColors.dark,
          ),
        ),
      ),
    );
  }
}
