import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/adaptive_progress.dart';
import '../../models/exercise_progress.dart';
import '../adaptive_learning_service.dart';
import '../challenge_session_store.dart';
import '../profile_store.dart';
import '../progress_service.dart';
import '../storage_scope.dart';
import 'cloud_progress_repository.dart';
import 'supabase_progress_repository.dart';

class SyncCoordinator extends ChangeNotifier {
  SyncCoordinator._({
    CloudProgressRepository? cloudRepository,
  }) : _cloudRepo = cloudRepository ?? SupabaseProgressRepository();

  static final SyncCoordinator instance = SyncCoordinator._();

  CloudProgressRepository _cloudRepo;

  bool _isSyncing = false;
  String? _lastError;
  DateTime? _lastSyncedAt;
  String? _activeEmail;

  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @visibleForTesting
  void configureForTesting(CloudProgressRepository repo) {
    _cloudRepo = repo;
  }

  Future<bool> loadAccountForUser({
    required String userId,
    String? email,
    String? preferredDisplayName,
  }) async {
    StorageScope.setActiveUser(userId);
    _activeEmail = email;
    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      final cloud = await _cloudRepo.fetchUserProgress(userId);

      if (cloud != null) {
        final resolvedProfile =
            cloud.profile.isDefaultName &&
                    preferredDisplayName != null &&
                    preferredDisplayName.trim().isNotEmpty
                ? cloud.profile.copyWith(
                    displayName: preferredDisplayName.trim(),
                  )
                : cloud.profile;

        await ProfileStore.instance.applyProfileForCurrentScope(resolvedProfile);
        await ProgressService.replaceAllForCurrentScope(cloud.exerciseProgress);
        await AdaptiveLearningService.replaceAllForCurrentScope(
          cloud.adaptiveProgress,
        );
        await ChallengeSessionStore.instance.applySnapshotForCurrentScope(
          cloud.challengeSessions,
        );
      } else {
        final fallbackName = (preferredDisplayName != null &&
                preferredDisplayName.trim().isNotEmpty)
            ? preferredDisplayName.trim()
            : (email != null && email.contains('@')
                ? email.split('@').first
                : 'Student Learner');

        final fresh = CloudUserProgress.freshDefault(
          userId: userId,
          displayName: fallbackName,
          email: email,
        );

        await ProfileStore.instance.applyProfileForCurrentScope(fresh.profile);
        await ProgressService.replaceAllForCurrentScope(
          const <String, ExerciseProgress>{},
        );
        await AdaptiveLearningService.replaceAllForCurrentScope(
          const <String, AdaptiveProgress>{},
        );
        await ChallengeSessionStore.instance.applySnapshotForCurrentScope(null);

        await _cloudRepo.upsertUserProgress(fresh);
      }

      _lastSyncedAt = DateTime.now();
      _lastError = null;
      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (_) {
      await ProfileStore.instance.load();
      await ChallengeSessionStore.instance.reloadForActiveScope();
      _lastError = 'Sync paused: using offline account cache.';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> syncCurrentUserProgress({String? email}) async {
    if (StorageScope.isGuest) return false;
    final userId = StorageScope.activeUserId;
    if (userId == null || userId.isEmpty) return false;

    final resolvedEmail = email ?? _activeEmail;
    if (email != null) {
      _activeEmail = email;
    }

    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      final profile = ProfileStore.instance.profile;
      final exercises = await ProgressService.getAllProgress();
      final adaptive = await AdaptiveLearningService.getAllProgress();
      final challengeSessions =
          ChallengeSessionStore.instance.exportSnapshotJson();

      final payload = CloudUserProgress(
        userId: userId,
        displayName: profile.isDefaultName
            ? (resolvedEmail ?? 'Student Learner')
            : profile.displayName,
        email: resolvedEmail,
        profile: profile,
        exerciseProgress: exercises,
        adaptiveProgress: adaptive,
        challengeSessions: challengeSessions,
        updatedAt: DateTime.now().toUtc(),
      );

      await _cloudRepo.upsertUserProgress(payload);

      _lastSyncedAt = DateTime.now();
      _lastError = null;
      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (_) {
      _lastError = 'Sync paused: changes saved locally for this account.';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> switchToGuestScope() async {
    StorageScope.setGuest();
    _activeEmail = null;
    await ProfileStore.instance.load();
    await ChallengeSessionStore.instance.reloadForActiveScope();
    _lastError = null;
    notifyListeners();
  }
}
