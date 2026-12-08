import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/adaptive_progress.dart';
import '../../models/exercise_progress.dart';
import '../../models/user_profile.dart';
import '../adaptive_learning_service.dart';
import '../progress_service.dart';
import '../profile_store.dart';
import 'cloud_progress_repository.dart';
import 'supabase_progress_repository.dart';

class SyncCoordinator extends ChangeNotifier {
  SyncCoordinator._({
    CloudProgressRepository? cloudRepository,
  }) : _cloudRepo = cloudRepository ?? SupabaseProgressRepository();

  static final SyncCoordinator instance = SyncCoordinator._();

  static const String _pendingMigrationKey = 'mathmash_pending_migration_v1';
  static const String _migratedUidKey = 'mathmash_migrated_uid_v1';

  CloudProgressRepository _cloudRepo;

  bool _isSyncing = false;
  String? _lastError;
  DateTime? _lastSyncedAt;

  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @visibleForTesting
  void configureForTesting(CloudProgressRepository repo) {
    _cloudRepo = repo;
  }

  Future<bool> hasPendingMigration() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_pendingMigrationKey) ?? false;
  }

  Future<void> markMigrationPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pendingMigrationKey, true);
    notifyListeners();
  }

  Future<bool> migrateGuestDataToAccount({
    required String userId,
    String? preferredDisplayName,
  }) async {
    if (_isSyncing) return false;
    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();

      await ProfileStore.instance.load();
      final localProfile = ProfileStore.instance.profile;
      final localExercises = await ProgressService.getAllProgress();
      final localAdaptive = await AdaptiveLearningService.getAllProgress();

      final cloudProfile = await _cloudRepo.fetchProfile(userId);
      final cloudExerciseList = await _cloudRepo.fetchExerciseProgress(userId);
      final cloudAdaptiveList = await _cloudRepo.fetchAdaptiveProgress(userId);

      final cloudExercises = <String, ExerciseProgress>{
        for (final item in cloudExerciseList) item.exerciseId: item,
      };
      final cloudAdaptive = <String, AdaptiveProgress>{
        for (final item in cloudAdaptiveList) item.topicId: item,
      };

      final resolvedName = _resolveDisplayName(
        localName: localProfile.displayName,
        cloudName: cloudProfile?.displayName,
        preferredName: preferredDisplayName,
      );

      final mergedProfile = UserProfile(
        displayName: resolvedName,
        schoolForm: cloudProfile?.schoolForm ?? localProfile.schoolForm,
        avatarId: cloudProfile?.avatarId ?? localProfile.avatarId,
        dailyGoal: cloudProfile?.dailyGoal ?? localProfile.dailyGoal,
        preferences: AppPreferences(
          defaultTimerEnabled: cloudProfile?.preferences.defaultTimerEnabled ??
              localProfile.preferences.defaultTimerEnabled,
          defaultSecondsPerQuestion:
              cloudProfile?.preferences.defaultSecondsPerQuestion ??
                  localProfile.preferences.defaultSecondsPerQuestion,
          largeTextEnabled: localProfile.preferences.largeTextEnabled ||
              (cloudProfile?.preferences.largeTextEnabled ?? false),
        ),
      );

      final allExerciseIds = <String>{
        ...localExercises.keys,
        ...cloudExercises.keys,
      };
      final mergedExercises = <ExerciseProgress>[];
      for (final id in allExerciseIds) {
        mergedExercises.add(
          _mergeExerciseItem(id, localExercises[id], cloudExercises[id]),
        );
      }

      final allTopicIds = <String>{
        ...localAdaptive.keys,
        ...cloudAdaptive.keys,
      };
      final mergedAdaptive = <AdaptiveProgress>[];
      for (final topicId in allTopicIds) {
        mergedAdaptive.add(
          _mergeAdaptiveItem(topicId, localAdaptive[topicId], cloudAdaptive[topicId]),
        );
      }

      await _cloudRepo.upsertProfile(userId, mergedProfile);
      if (mergedExercises.isNotEmpty) {
        await _cloudRepo.upsertExerciseProgress(userId, mergedExercises);
      }
      if (mergedAdaptive.isNotEmpty) {
        await _cloudRepo.upsertAdaptiveProgress(userId, mergedAdaptive);
      }

      await _writeMergedLocalState(
        prefs: prefs,
        profile: mergedProfile,
        exercises: mergedExercises,
        adaptive: mergedAdaptive,
      );

      await prefs.setBool(_pendingMigrationKey, false);
      await prefs.setString(_migratedUidKey, userId);

      _lastSyncedAt = DateTime.now();
      _lastError = null;
      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_pendingMigrationKey, true);
      } catch (_) {}
      _lastError = 'Sync paused: local progress is safely saved.';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  String _resolveDisplayName({
    required String localName,
    String? cloudName,
    String? preferredName,
  }) {
    if (preferredName != null && preferredName.trim().isNotEmpty) {
      return preferredName.trim();
    }
    if (cloudName != null &&
        cloudName.trim().isNotEmpty &&
        cloudName.trim() != 'Guest Learner') {
      return cloudName.trim();
    }
    if (localName.trim().isNotEmpty && localName.trim() != 'Guest Learner') {
      return localName.trim();
    }
    return 'Student Learner';
  }

  ExerciseProgress _mergeExerciseItem(
    String exerciseId,
    ExerciseProgress? local,
    ExerciseProgress? cloud,
  ) {
    if (local == null) return cloud!;
    if (cloud == null) return local;

    final localIsNewer = !local.lastCompleted.isBefore(cloud.lastCompleted);
    final latestScore = localIsNewer ? local.latestScore : cloud.latestScore;
    final lastCompleted =
        localIsNewer ? local.lastCompleted : cloud.lastCompleted;
    final totalQuestions = math.max(local.totalQuestions, cloud.totalQuestions);
    final bestScore = math.max(local.bestScore, cloud.bestScore);
    final attempts = math.max(local.attempts, cloud.attempts);

    return ExerciseProgress(
      exerciseId: exerciseId,
      latestScore: latestScore,
      bestScore: bestScore,
      totalQuestions: totalQuestions,
      attempts: attempts,
      lastCompleted: lastCompleted,
    );
  }

  AdaptiveProgress _mergeAdaptiveItem(
    String topicId,
    AdaptiveProgress? local,
    AdaptiveProgress? cloud,
  ) {
    if (local == null) return cloud!;
    if (cloud == null) return local;

    final localHasMoreData = local.totalAnswered >= cloud.totalAnswered;
    return AdaptiveProgress(
      topicId: topicId,
      difficultyLevel: math.max(local.difficultyLevel, cloud.difficultyLevel)
          .clamp(1, 3),
      correctStreak:
          localHasMoreData ? local.correctStreak : cloud.correctStreak,
      incorrectStreak:
          localHasMoreData ? local.incorrectStreak : cloud.incorrectStreak,
      totalCorrect: math.max(local.totalCorrect, cloud.totalCorrect),
      totalAnswered: math.max(local.totalAnswered, cloud.totalAnswered),
    );
  }

  Future<void> _writeMergedLocalState({
    required SharedPreferences prefs,
    required UserProfile profile,
    required List<ExerciseProgress> exercises,
    required List<AdaptiveProgress> adaptive,
  }) async {
    await ProfileStore.instance.updateProfile(
      displayName: profile.displayName,
      schoolForm: profile.schoolForm,
      avatarId: profile.avatarId,
      dailyGoal: profile.dailyGoal,
    );
    await ProfileStore.instance.updatePreferences(
      defaultTimerEnabled: profile.preferences.defaultTimerEnabled,
      defaultSecondsPerQuestion: profile.preferences.defaultSecondsPerQuestion,
      largeTextEnabled: profile.preferences.largeTextEnabled,
    );

    final exerciseMap = <String, dynamic>{};
    for (final item in exercises) {
      exerciseMap[item.exerciseId] = item.toJson();
    }
    await prefs.setString(
      'mathmash_exercise_progress',
      jsonEncode(exerciseMap),
    );

    final adaptiveMap = <String, dynamic>{};
    for (final item in adaptive) {
      adaptiveMap[item.topicId] = item.toJson();
    }
    await prefs.setString(
      'mathmash_adaptive_progress',
      jsonEncode(adaptiveMap),
    );
  }
}