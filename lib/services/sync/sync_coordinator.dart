import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/adaptive_progress.dart';
import '../../models/exercise_progress.dart';
import '../../models/user_profile.dart';
import '../adaptive_learning_service.dart';
import '../challenge_session_store.dart';
import '../profile_store.dart';
import '../progress_service.dart';
import '../storage_scope.dart';
import 'cloud_progress_repository.dart';
import 'supabase_progress_repository.dart';

class _LocalGuestSnapshot {
  const _LocalGuestSnapshot({
    required this.profile,
    required this.exercises,
    required this.adaptive,
    required this.challengeSessions,
  });

  final UserProfile? profile;
  final Map<String, ExerciseProgress> exercises;
  final Map<String, AdaptiveProgress> adaptive;
  final Map<String, dynamic> challengeSessions;

  bool get hasProgress {
    final totalSessions =
        (challengeSessions['totalSessionsCompleted'] as num?)?.toInt() ?? 0;
    final history = challengeSessions['history'];
    final hasChallenges =
        totalSessions > 0 || (history is List && history.isNotEmpty);
    return exercises.isNotEmpty || adaptive.isNotEmpty || hasChallenges;
  }
}

class SyncCoordinator extends ChangeNotifier {
  SyncCoordinator._({
    CloudProgressRepository? cloudRepository,
  }) : _cloudRepo = cloudRepository ?? SupabaseProgressRepository();

  static final SyncCoordinator instance = SyncCoordinator._();

  static const String _exerciseBaseKey = 'mathmash_exercise_progress';
  static const String _adaptiveBaseKey = 'mathmash_adaptive_progress';

  CloudProgressRepository _cloudRepo;

  bool _isSyncing = false;
  String? _lastError;
  DateTime? _lastSyncedAt;
  String? _activeEmail;

  Future<bool>? _activeSyncFuture;
  bool _pendingResync = false;
  bool _pendingIncludeLocalGuest = false;
  String? _pendingEmail;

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
    bool migrateGuestOnNewAccount = false,
  }) async {
    final guestSnapshot = await _readLocalGuestSnapshot();

    StorageScope.setActiveUser(userId);
    _activeEmail = email;
    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      if (!_cloudRepo.isAvailable) {
        final localExercises = await ProgressService.getAllProgress();
        final localAdaptive = await AdaptiveLearningService.getAllProgress();
        await ChallengeSessionStore.instance.reloadForActiveScope();
        await ProfileStore.instance.load();

        final localAccountEmpty = localExercises.isEmpty &&
            localAdaptive.isEmpty &&
            ChallengeSessionStore.instance.totalSessionsCompleted == 0;

        if ((migrateGuestOnNewAccount || localAccountEmpty) &&
            guestSnapshot.hasProgress) {
          final fallbackName = _resolveDisplayName(
            preferredDisplayName: preferredDisplayName,
            guestProfile: guestSnapshot.profile,
            email: email,
          );
          final resolvedProfile =
              (guestSnapshot.profile ?? ProfileStore.instance.profile).copyWith(
            displayName: fallbackName,
          );
          await _applyAllForCurrentScope(
            profile: resolvedProfile,
            exercises: _mergeExercises(localExercises, guestSnapshot.exercises),
            adaptive: _mergeAdaptive(localAdaptive, guestSnapshot.adaptive),
            challengeSessions: _mergeChallengeSnapshots(
              ChallengeSessionStore.instance.exportSnapshotJson(),
              guestSnapshot.challengeSessions,
            ),
          );
        } else if (preferredDisplayName != null &&
            preferredDisplayName.trim().isNotEmpty &&
            ProfileStore.instance.profile.isDefaultName) {
          await ProfileStore.instance.applyProfileForCurrentScope(
            ProfileStore.instance.profile.copyWith(
              displayName: preferredDisplayName.trim(),
            ),
          );
        }

        _lastError =
            'Cloud sync unavailable: progress saved locally for this account.';
        _isSyncing = false;
        notifyListeners();
        return false;
      }

      final cloud = await _cloudRepo.fetchUserProgress(userId);
      final cloudIsEmpty = _isCloudProgressEmpty(cloud);

      if (cloud != null && !cloudIsEmpty) {
        final resolvedProfile = cloud.profile.isDefaultName &&
                preferredDisplayName != null &&
                preferredDisplayName.trim().isNotEmpty
            ? cloud.profile.copyWith(
                displayName: preferredDisplayName.trim(),
              )
            : cloud.profile;

        if (migrateGuestOnNewAccount && guestSnapshot.hasProgress) {
          final merged = CloudUserProgress(
            userId: userId,
            displayName: resolvedProfile.isDefaultName
                ? _resolveDisplayName(
                    preferredDisplayName: preferredDisplayName,
                    guestProfile: guestSnapshot.profile,
                    email: email,
                  )
                : resolvedProfile.displayName,
            email: email ?? cloud.email,
            profile: resolvedProfile,
            exerciseProgress: _mergeExercises(
              cloud.exerciseProgress,
              guestSnapshot.exercises,
            ),
            adaptiveProgress: _mergeAdaptive(
              cloud.adaptiveProgress,
              guestSnapshot.adaptive,
            ),
            challengeSessions: _mergeChallengeSnapshots(
              cloud.challengeSessions,
              guestSnapshot.challengeSessions,
            ),
            updatedAt: DateTime.now().toUtc(),
          );
          await _applyAllForCurrentScope(
            profile: merged.profile,
            exercises: merged.exerciseProgress,
            adaptive: merged.adaptiveProgress,
            challengeSessions: merged.challengeSessions,
          );
          await _cloudRepo.upsertUserProgress(merged);
        } else {
          await _applyAllForCurrentScope(
            profile: resolvedProfile,
            exercises: cloud.exerciseProgress,
            adaptive: cloud.adaptiveProgress,
            challengeSessions: cloud.challengeSessions,
          );
        }
      } else {
        final shouldMoveGuest =
            guestSnapshot.hasProgress && (migrateGuestOnNewAccount || cloudIsEmpty);
        final fallbackName = _resolveDisplayName(
          preferredDisplayName: preferredDisplayName,
          guestProfile: shouldMoveGuest
              ? (cloud?.profile ?? guestSnapshot.profile)
              : cloud?.profile,
          email: email ?? cloud?.email,
        );

        final CloudUserProgress initialProgress;
        if (shouldMoveGuest) {
          final hasCloudName = cloud != null && !cloud.profile.isDefaultName;
          final baseProfile = hasCloudName
              ? cloud.profile
              : (guestSnapshot.profile ?? const UserProfile());
          final hasExplicitName = preferredDisplayName != null &&
              preferredDisplayName.trim().isNotEmpty;
          final resolvedProfile = hasCloudName
              ? baseProfile
              : (hasExplicitName || baseProfile.isDefaultName)
                  ? baseProfile.copyWith(displayName: fallbackName)
                  : baseProfile;
          initialProgress = CloudUserProgress(
            userId: userId,
            displayName: resolvedProfile.isDefaultName
                ? fallbackName
                : resolvedProfile.displayName,
            email: email ?? cloud?.email,
            profile: resolvedProfile,
            exerciseProgress: guestSnapshot.exercises,
            adaptiveProgress: guestSnapshot.adaptive,
            challengeSessions: guestSnapshot.challengeSessions,
            updatedAt: DateTime.now().toUtc(),
          );
        } else {
          initialProgress = cloud ??
              CloudUserProgress.freshDefault(
                userId: userId,
                displayName: fallbackName,
                email: email,
              );
        }

        await _applyAllForCurrentScope(
          profile: initialProgress.profile,
          exercises: initialProgress.exerciseProgress,
          adaptive: initialProgress.adaptiveProgress,
          challengeSessions: initialProgress.challengeSessions,
        );
        await _cloudRepo.upsertUserProgress(initialProgress);
      }

      _lastSyncedAt = DateTime.now();
      _lastError = null;
      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (error, stackTrace) {
      debugPrint('SyncCoordinator.loadAccountForUser failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      await ProfileStore.instance.load();
      await ChallengeSessionStore.instance.reloadForActiveScope();
      _lastError = 'Sync paused: using offline account cache.';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> syncCurrentUserProgress({
    String? email,
    bool includeLocalGuestData = false,
  }) {
    if (StorageScope.isGuest) return Future<bool>.value(false);
    final userId = StorageScope.activeUserId;
    if (userId == null || userId.isEmpty) return Future<bool>.value(false);

    if (_activeSyncFuture != null) {
      _pendingResync = true;
      _pendingIncludeLocalGuest =
          _pendingIncludeLocalGuest || includeLocalGuestData;
      if (email != null) {
        _pendingEmail = email;
      }
      return _activeSyncFuture!;
    }

    final future = _runSyncLoop(
      initialEmail: email,
      initialIncludeLocalGuestData: includeLocalGuestData,
    );
    _activeSyncFuture = future;
    return future;
  }

  Future<bool> _runSyncLoop({
    String? initialEmail,
    required bool initialIncludeLocalGuestData,
  }) async {
    bool lastResult = false;
    String? nextEmail = initialEmail;
    bool nextIncludeLocalGuest = initialIncludeLocalGuestData;

    try {
      while (true) {
        _pendingResync = false;
        _pendingIncludeLocalGuest = false;
        _pendingEmail = null;

        if (StorageScope.isGuest) break;
        final userId = StorageScope.activeUserId;
        if (userId == null || userId.isEmpty) break;

        lastResult = await _performSingleSync(
          userId: userId,
          email: nextEmail,
          includeLocalGuestData: nextIncludeLocalGuest,
        );

        if (!_pendingResync) break;
        nextEmail = _pendingEmail;
        nextIncludeLocalGuest = _pendingIncludeLocalGuest;
      }
      return lastResult;
    } finally {
      _activeSyncFuture = null;
      _pendingResync = false;
      _pendingIncludeLocalGuest = false;
      _pendingEmail = null;
    }
  }

  Future<bool> _performSingleSync({
    required String userId,
    String? email,
    bool includeLocalGuestData = false,
  }) async {
    final resolvedEmail = email ?? _activeEmail;
    if (email != null) {
      _activeEmail = email;
    }

    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      var profile = ProfileStore.instance.profile;
      var exercises = await ProgressService.getAllProgress();
      var adaptive = await AdaptiveLearningService.getAllProgress();
      var challengeSessions =
          ChallengeSessionStore.instance.exportSnapshotJson();

      if (includeLocalGuestData) {
        final guestSnapshot = await _readLocalGuestSnapshot();
        if (guestSnapshot.hasProgress) {
          exercises = _mergeExercises(exercises, guestSnapshot.exercises);
          adaptive = _mergeAdaptive(adaptive, guestSnapshot.adaptive);
          challengeSessions = _mergeChallengeSnapshots(
            challengeSessions,
            guestSnapshot.challengeSessions,
          );
          if (profile.isDefaultName &&
              guestSnapshot.profile != null &&
              !guestSnapshot.profile!.isDefaultName) {
            profile = profile.copyWith(
              displayName: guestSnapshot.profile!.displayName,
            );
          }

          await _applyAllForCurrentScope(
            profile: profile,
            exercises: exercises,
            adaptive: adaptive,
            challengeSessions: challengeSessions,
          );
        }
      }

      if (!_cloudRepo.isAvailable) {
        _lastError = includeLocalGuestData
            ? 'Local progress saved to this account, but cloud sync is unavailable.'
            : 'Cloud sync is unavailable. Changes saved locally for this account.';
        _isSyncing = false;
        notifyListeners();
        return false;
      }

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
    } catch (error, stackTrace) {
      debugPrint('SyncCoordinator.syncCurrentUserProgress failed: $error');
      debugPrintStack(stackTrace: stackTrace);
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

  Future<void> _applyAllForCurrentScope({
    required UserProfile profile,
    required Map<String, ExerciseProgress> exercises,
    required Map<String, AdaptiveProgress> adaptive,
    required Map<String, dynamic> challengeSessions,
  }) async {
    await ProfileStore.instance.applyProfileForCurrentScope(profile);
    await ProgressService.replaceAllForCurrentScope(exercises);
    await AdaptiveLearningService.replaceAllForCurrentScope(adaptive);
    await ChallengeSessionStore.instance.applySnapshotForCurrentScope(
      challengeSessions.isEmpty ? null : challengeSessions,
    );
  }

  Future<_LocalGuestSnapshot> _readLocalGuestSnapshot() async {
    final wasGuest = StorageScope.isGuest;
    if (wasGuest) {
      if (!ProfileStore.instance.isLoaded) {
        await ProfileStore.instance.load();
      }
      if (!ChallengeSessionStore.instance.isLoaded) {
        await ChallengeSessionStore.instance.load();
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      final profile = _readGuestProfile(
        prefs,
        fallbackProfile: wasGuest ? ProfileStore.instance.profile : null,
      );
      final exercises = _readGuestExercises(prefs);
      final adaptive = _readGuestAdaptive(prefs);
      var challengeSessions = _readGuestChallengeSessions(prefs);
      if (challengeSessions.isEmpty &&
          wasGuest &&
          ChallengeSessionStore.instance.totalSessionsCompleted > 0) {
        challengeSessions =
            ChallengeSessionStore.instance.exportSnapshotJson();
      }

      return _LocalGuestSnapshot(
        profile: profile,
        exercises: exercises,
        adaptive: adaptive,
        challengeSessions: challengeSessions,
      );
    } catch (_) {
      return _LocalGuestSnapshot(
        profile: wasGuest ? ProfileStore.instance.profile : null,
        exercises: const <String, ExerciseProgress>{},
        adaptive: const <String, AdaptiveProgress>{},
        challengeSessions: wasGuest
            ? ChallengeSessionStore.instance.exportSnapshotJson()
            : const <String, dynamic>{},
      );
    }
  }

  String? _readGuestRaw(SharedPreferences prefs, String baseKey) {
    final scoped = prefs.getString('guest_$baseKey');
    if (scoped != null && scoped.isNotEmpty) return scoped;
    final legacy = prefs.getString(baseKey);
    if (legacy != null && legacy.isNotEmpty) return legacy;
    return null;
  }

  UserProfile? _readGuestProfile(
    SharedPreferences prefs, {
    UserProfile? fallbackProfile,
  }) {
    final raw = _readGuestRaw(prefs, ProfileStore.storageKey);
    if (raw == null) return fallbackProfile;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return UserProfile.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return fallbackProfile;
  }

  Map<String, ExerciseProgress> _readGuestExercises(SharedPreferences prefs) {
    final raw = _readGuestRaw(prefs, _exerciseBaseKey);
    if (raw == null) return <String, ExerciseProgress>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, ExerciseProgress>{};
      final result = <String, ExerciseProgress>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map) {
          result[entry.key.toString()] = ExerciseProgress.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
      return result;
    } catch (_) {
      return <String, ExerciseProgress>{};
    }
  }

  Map<String, AdaptiveProgress> _readGuestAdaptive(SharedPreferences prefs) {
    final raw = _readGuestRaw(prefs, _adaptiveBaseKey);
    if (raw == null) return <String, AdaptiveProgress>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, AdaptiveProgress>{};
      final result = <String, AdaptiveProgress>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map) {
          result[entry.key.toString()] = AdaptiveProgress.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
      return result;
    } catch (_) {
      return <String, AdaptiveProgress>{};
    }
  }

  Map<String, dynamic> _readGuestChallengeSessions(SharedPreferences prefs) {
    final raw = _readGuestRaw(prefs, ChallengeSessionStore.storageKey);
    if (raw == null) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  bool _isCloudProgressEmpty(CloudUserProgress? cloud) {
    if (cloud == null) return true;
    final totalSessions =
        (cloud.challengeSessions['totalSessionsCompleted'] as num?)?.toInt() ??
            0;
    final history = cloud.challengeSessions['history'];
    final hasChallengeData =
        totalSessions > 0 || (history is List && history.isNotEmpty);
    return cloud.exerciseProgress.isEmpty &&
        cloud.adaptiveProgress.isEmpty &&
        !hasChallengeData;
  }

  String _resolveDisplayName({
    String? preferredDisplayName,
    UserProfile? guestProfile,
    String? email,
  }) {
    if (preferredDisplayName != null &&
        preferredDisplayName.trim().isNotEmpty) {
      return preferredDisplayName.trim();
    }
    if (guestProfile != null && !guestProfile.isDefaultName) {
      return guestProfile.displayName;
    }
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Student Learner';
  }

  Map<String, ExerciseProgress> _mergeExercises(
    Map<String, ExerciseProgress> primary,
    Map<String, ExerciseProgress> secondary,
  ) {
    final merged = Map<String, ExerciseProgress>.from(primary);
    for (final entry in secondary.entries) {
      final existing = merged[entry.key];
      if (existing == null) {
        merged[entry.key] = entry.value;
        continue;
      }

      final guest = entry.value;
      final useGuestLatest = guest.lastCompleted.isAfter(existing.lastCompleted);
      merged[entry.key] = ExerciseProgress(
        exerciseId: existing.exerciseId,
        latestScore: useGuestLatest ? guest.latestScore : existing.latestScore,
        bestScore: math.max(existing.bestScore, guest.bestScore),
        totalQuestions: math.max(existing.totalQuestions, guest.totalQuestions),
        attempts: math.max(existing.attempts, guest.attempts),
        lastCompleted:
            useGuestLatest ? guest.lastCompleted : existing.lastCompleted,
      );
    }
    return merged;
  }

  Map<String, AdaptiveProgress> _mergeAdaptive(
    Map<String, AdaptiveProgress> primary,
    Map<String, AdaptiveProgress> secondary,
  ) {
    final merged = Map<String, AdaptiveProgress>.from(primary);
    for (final entry in secondary.entries) {
      final existing = merged[entry.key];
      if (existing == null) {
        merged[entry.key] = entry.value;
        continue;
      }

      final guest = entry.value;
      final totalAnswered = math.max(existing.totalAnswered, guest.totalAnswered);
      final totalCorrect = math
          .max(existing.totalCorrect, guest.totalCorrect)
          .clamp(0, totalAnswered)
          .toInt();
      final preferGuestStreaks = guest.totalAnswered > existing.totalAnswered;

      merged[entry.key] = AdaptiveProgress(
        topicId: existing.topicId,
        difficultyLevel: math
            .max(existing.difficultyLevel, guest.difficultyLevel)
            .clamp(1, 3)
            .toInt(),
        correctStreak:
            preferGuestStreaks ? guest.correctStreak : existing.correctStreak,
        incorrectStreak: preferGuestStreaks
            ? guest.incorrectStreak
            : existing.incorrectStreak,
        totalCorrect: totalCorrect,
        totalAnswered: totalAnswered,
      );
    }
    return merged;
  }

  Map<String, dynamic> _mergeChallengeSnapshots(
    Map<String, dynamic> primary,
    Map<String, dynamic> secondary,
  ) {
    if (primary.isEmpty) return Map<String, dynamic>.from(secondary);
    if (secondary.isEmpty) return Map<String, dynamic>.from(primary);

    final mergedHistory = <Map<String, dynamic>>[];
    final seenKeys = <String>{};

    void addHistoryFrom(Map<String, dynamic> source) {
      final rawHistory = source['history'];
      if (rawHistory is! List) return;
      for (final item in rawHistory) {
        if (item is! Map) continue;
        final normalized = Map<String, dynamic>.from(item);
        final key = _challengeHistoryKey(normalized);
        if (seenKeys.add(key)) {
          mergedHistory.add(normalized);
        }
      }
    }

    addHistoryFrom(primary);
    addHistoryFrom(secondary);

    mergedHistory.sort((a, b) {
      final aDate = DateTime.tryParse(a['completedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = DateTime.tryParse(b['completedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    final primaryTotal =
        (primary['totalSessionsCompleted'] as num?)?.toInt() ?? 0;
    final secondaryTotal =
        (secondary['totalSessionsCompleted'] as num?)?.toInt() ?? 0;
    final primaryStreak = (primary['bestOverallStreak'] as num?)?.toInt() ?? 0;
    final secondaryStreak =
        (secondary['bestOverallStreak'] as num?)?.toInt() ?? 0;

    if (mergedHistory.isNotEmpty) {
      return <String, dynamic>{
        'totalSessionsCompleted': math.max(
          mergedHistory.length,
          math.max(primaryTotal, secondaryTotal),
        ),
        'bestOverallStreak': math.max(primaryStreak, secondaryStreak),
        'history': mergedHistory,
      };
    }

    return <String, dynamic>{
      'totalSessionsCompleted': math.max(primaryTotal, secondaryTotal),
      'bestOverallStreak': math.max(primaryStreak, secondaryStreak),
      'history': const <Map<String, dynamic>>[],
      'byMode': _mergeStatsMap(primary['byMode'], secondary['byMode']),
      'byModeAndForm': _mergeStatsMap(
        primary['byModeAndForm'],
        secondary['byModeAndForm'],
      ),
      'byFormAndTopic': _mergeStatsMap(
        primary['byFormAndTopic'],
        secondary['byFormAndTopic'],
      ),
    };
  }

  String _challengeHistoryKey(Map<String, dynamic> entry) {
    final config = entry['config'] is Map
        ? Map<String, dynamic>.from(entry['config'] as Map)
        : const <String, dynamic>{};
    return '${entry['completedAt']}|${config['mode']}|${config['form']}|'
        '${config['topic']}|${entry['score']}|${entry['totalQuestions']}|'
        '${entry['bestStreak']}';
  }

  Map<String, dynamic> _mergeStatsMap(dynamic primaryRaw, dynamic secondaryRaw) {
    final result = <String, dynamic>{};
    if (primaryRaw is Map) {
      for (final entry in primaryRaw.entries) {
        if (entry.value is Map) {
          result[entry.key.toString()] =
              Map<String, dynamic>.from(entry.value as Map);
        }
      }
    }
    if (secondaryRaw is Map) {
      for (final entry in secondaryRaw.entries) {
        if (entry.value is! Map) continue;
        final key = entry.key.toString();
        final guest = Map<String, dynamic>.from(entry.value as Map);
        final existing = result[key];
        if (existing is! Map) {
          result[key] = guest;
          continue;
        }
        final existingMap = Map<String, dynamic>.from(existing);
        final existingAcc =
            (existingMap['bestAccuracyPercent'] as num?)?.toInt() ?? 0;
        final guestAcc = (guest['bestAccuracyPercent'] as num?)?.toInt() ?? 0;
        final existingScore = (existingMap['bestScore'] as num?)?.toInt() ?? 0;
        final guestScore = (guest['bestScore'] as num?)?.toInt() ?? 0;
        final pickGuestScore = guestAcc > existingAcc ||
            (guestAcc == existingAcc && guestScore >= existingScore);

        final existingPlayed =
            DateTime.tryParse(existingMap['lastPlayed']?.toString() ?? '');
        final guestPlayed =
            DateTime.tryParse(guest['lastPlayed']?.toString() ?? '');
        final useGuestPlayed = guestPlayed != null &&
            (existingPlayed == null || guestPlayed.isAfter(existingPlayed));

        result[key] = <String, dynamic>{
          'attempts': math.max(
            (existingMap['attempts'] as num?)?.toInt() ?? 0,
            (guest['attempts'] as num?)?.toInt() ?? 0,
          ),
          'bestScore': pickGuestScore ? guestScore : existingScore,
          'bestTotal': pickGuestScore
              ? ((guest['bestTotal'] as num?)?.toInt() ?? 0)
              : ((existingMap['bestTotal'] as num?)?.toInt() ?? 0),
          'bestAccuracyPercent': math.max(existingAcc, guestAcc),
          'bestStreak': math.max(
            (existingMap['bestStreak'] as num?)?.toInt() ?? 0,
            (guest['bestStreak'] as num?)?.toInt() ?? 0,
          ),
          'lastPlayed': useGuestPlayed
              ? guest['lastPlayed']
              : existingMap['lastPlayed'],
        };
      }
    }
    return result;
  }
}
