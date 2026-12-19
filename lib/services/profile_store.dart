import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/challenge_models.dart';
import '../models/user_profile.dart';
import 'adaptive_learning_service.dart';
import 'challenge_session_store.dart';
import 'progress_service.dart';
import 'storage_scope.dart';
import 'sync/sync_coordinator.dart';

class ProfileStore extends ChangeNotifier {
  static const String storageKey = 'mathmash_user_profile_v1';

  static String get _activeStorageKey => StorageScope.key(storageKey);

  static final ProfileStore instance = ProfileStore();

  ProfileStore({UserProfile? initialProfile})
      : _profile = initialProfile ?? const UserProfile();

  UserProfile _profile;
  bool _isLoaded = false;

  UserProfile get profile => _profile;
  bool get isLoaded => _isLoaded;

  Future<void> load() async {
    _profile = const UserProfile();
    try {
      final prefs = await SharedPreferences.getInstance();
      String? saved = prefs.getString(_activeStorageKey);
      if ((saved == null || saved.isEmpty) && StorageScope.isGuest) {
        saved = prefs.getString(storageKey);
      }
      if (saved != null && saved.isNotEmpty) {
        final decoded = jsonDecode(saved);
        if (decoded is Map) {
          _profile = UserProfile.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
      }
    } catch (_) {
      // Keep in-memory defaults if storage is unavailable or corrupted.
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  Future<void> applyProfileForCurrentScope(UserProfile profile) async {
    _profile = profile;
    _isLoaded = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeStorageKey, jsonEncode(_profile.toJson()));
    } catch (_) {
      // Keep in-memory state if persistence fails.
    }
  }

  Future<void> updateProfile({
    String? displayName,
    SchoolForm? schoolForm,
    String? avatarId,
    int? dailyGoal,
  }) async {
    String nextName = _profile.displayName;
    if (displayName != null) {
      final trimmed = displayName.trim();
      nextName = trimmed.isEmpty ? UserProfile.defaultDisplayName : trimmed;
    }

    final nextAvatarId = avatarId != null
        ? AvatarPreset.byId(avatarId).id
        : _profile.avatarId;

    final nextDailyGoal =
        dailyGoal != null ? dailyGoal.clamp(5, 50) : _profile.dailyGoal;

    _profile = _profile.copyWith(
      displayName: nextName,
      schoolForm: schoolForm ?? _profile.schoolForm,
      avatarId: nextAvatarId,
      dailyGoal: nextDailyGoal,
    );

    notifyListeners();
    await _persist();
  }

  Future<void> updatePreferences({
    bool? defaultTimerEnabled,
    int? defaultSecondsPerQuestion,
    bool? largeTextEnabled,
  }) async {
    final safeSeconds = defaultSecondsPerQuestion != null &&
            AppPreferences.timerDurationOptions
                .contains(defaultSecondsPerQuestion)
        ? defaultSecondsPerQuestion
        : _profile.preferences.defaultSecondsPerQuestion;

    _profile = _profile.copyWith(
      preferences: _profile.preferences.copyWith(
        defaultTimerEnabled: defaultTimerEnabled,
        defaultSecondsPerQuestion: safeSeconds,
        largeTextEnabled: largeTextEnabled,
      ),
    );

    notifyListeners();
    await _persist();
  }

  Future<void> resetProfileToDefaults() async {
    _profile = const UserProfile();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeStorageKey);
      if (StorageScope.isGuest) {
        await prefs.remove(storageKey);
      }
    } catch (_) {
      // Ignore storage errors in environments without SharedPreferences.
    }

    if (identical(this, ProfileStore.instance) && !StorageScope.isGuest) {
      unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
    }
  }

  Future<void> resetAllLearningProgress({
    ChallengeSessionStore? challengeStore,
  }) async {
    try {
      await ProgressService.clearProgress(syncToCloud: false);
    } catch (_) {
      // Ignore storage errors if SharedPreferences is unavailable.
    }
    try {
      await AdaptiveLearningService.clearAll(syncToCloud: false);
    } catch (_) {
      // Ignore storage errors if SharedPreferences is unavailable.
    }
    await (challengeStore ?? ChallengeSessionStore.instance)
        .resetAsync(syncToCloud: false);
    notifyListeners();

    if (identical(this, ProfileStore.instance) && !StorageScope.isGuest) {
      unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeStorageKey, jsonEncode(_profile.toJson()));
    } catch (_) {
      // Keep in-memory state if persistence fails.
    }

    if (identical(this, ProfileStore.instance) && !StorageScope.isGuest) {
      unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
    }
  }
}
