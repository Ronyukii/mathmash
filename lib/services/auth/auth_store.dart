import 'dart:async';

import 'package:flutter/foundation.dart';

import '../storage_scope.dart';
import '../sync/sync_coordinator.dart';
import 'auth_service.dart';
import 'supabase_auth_service.dart';

class AuthStore extends ChangeNotifier {
  AuthStore._({
    AuthService? authService,
    SyncCoordinator? syncCoordinator,
  })  : _authService = authService ?? SupabaseAuthService(),
        _syncCoordinator = syncCoordinator ?? SyncCoordinator.instance {
    _currentUser = _authService.currentUser;
    StorageScope.setActiveUser(_currentUser?.id);
    _attachAuthListener();
    if (_currentUser != null) {
      unawaited(
        _syncCoordinator.loadAccountForUser(
          userId: _currentUser!.id,
          email: _currentUser!.email,
          preferredDisplayName: _currentUser!.displayName,
        ),
      );
    }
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

  void _attachAuthListener() {
    _subscription?.cancel();
    _subscription = _authService.authStateChanges.listen((user) {
      if (_isBusy) return;
      if (user?.id == _currentUser?.id) return;
      _currentUser = user;
      if (user != null) {
        StorageScope.setActiveUser(user.id);
        unawaited(
          _syncCoordinator.loadAccountForUser(
            userId: user.id,
            email: user.email,
            preferredDisplayName: user.displayName,
          ),
        );
      } else {
        unawaited(_syncCoordinator.switchToGuestScope());
      }
      notifyListeners();
    });
  }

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
    StorageScope.setActiveUser(_currentUser?.id);
    _attachAuthListener();
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();

    try {
      final result = await _authService.signInWithEmail(
        email: email,
        password: password,
      );

      if (!result.success || result.user == null) {
        _lastError = result.errorMessage ?? 'Sign-in failed.';
        return false;
      }

      _currentUser = result.user;
      await _syncCoordinator.loadAccountForUser(
        userId: result.user!.id,
        email: result.user!.email,
        preferredDisplayName: result.user!.displayName,
      );
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();

    try {
      final result = await _authService.signUpWithEmail(
        displayName: displayName,
        email: email,
        password: password,
      );

      if (!result.success || result.user == null) {
        _lastError = result.errorMessage ?? 'Sign-up failed.';
        return false;
      }

      _currentUser = result.user;
      await _syncCoordinator.loadAccountForUser(
        userId: result.user!.id,
        email: result.user!.email,
        preferredDisplayName: displayName,
        migrateGuestOnNewAccount: true,
      );
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();

    try {
      await _authService.signOut();
      _currentUser = null;
      await _syncCoordinator.switchToGuestScope();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
