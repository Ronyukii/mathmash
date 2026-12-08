import 'dart:async';

import 'package:flutter/foundation.dart';

import '../sync/sync_coordinator.dart';
import 'auth_service.dart';
import 'supabase_auth_service.dart';

class AuthStore extends ChangeNotifier {
  AuthStore._({
    AuthService? authService,
    SyncCoordinator? syncCoordinator,
  })  : _authService = authService ?? SupabaseAuthService(),
        _syncCoordinator = syncCoordinator ?? SyncCoordinator.instance {
    _subscription = _authService.authStateChanges.listen((user) {
      _currentUser = user;
      notifyListeners();
    });
    _currentUser = _authService.currentUser;
  }

  static final AuthStore instance = AuthStore._();

  AuthService _authService;
  SyncCoordinator _syncCoordinator;
  StreamSubscription<AuthUser?>? _subscription;

  AuthUser? _currentUser;
  bool _isBusy = false;
  String? _lastError;

  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isGuest => _currentUser == null;
  bool get isBusy => _isBusy;
  String? get lastError => _lastError;

  @visibleForTesting
  void configureForTesting({
    required AuthService authService,
    SyncCoordinator? syncCoordinator,
  }) {
    _authService = authService;
    if (syncCoordinator != null) {
      _syncCoordinator = syncCoordinator;
    }
    _currentUser = _authService.currentUser;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();

    final result = await _authService.signInWithEmail(
      email: email,
      password: password,
    );

    if (!result.success || result.user == null) {
      _lastError = result.errorMessage ?? 'Sign-in failed.';
      _isBusy = false;
      notifyListeners();
      return false;
    }

    _currentUser = result.user;
    await _syncCoordinator.migrateGuestDataToAccount(
      userId: result.user!.id,
      preferredDisplayName: result.user!.displayName,
    );

    _isBusy = false;
    notifyListeners();
    return true;
  }

  Future<bool> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();

    final result = await _authService.signUpWithEmail(
      displayName: displayName,
      email: email,
      password: password,
    );

    if (!result.success || result.user == null) {
      _lastError = result.errorMessage ?? 'Sign-up failed.';
      _isBusy = false;
      notifyListeners();
      return false;
    }

    _currentUser = result.user;
    await _syncCoordinator.migrateGuestDataToAccount(
      userId: result.user!.id,
      preferredDisplayName: displayName,
    );

    _isBusy = false;
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();

    await _authService.signOut();
    _currentUser = null;
    _isBusy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}