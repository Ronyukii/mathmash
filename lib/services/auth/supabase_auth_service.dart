import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import 'auth_service.dart';

class SupabaseAuthService implements AuthService {
  final supa.SupabaseClient? _client;

  SupabaseAuthService({supa.SupabaseClient? client}) : _client = client;

  supa.SupabaseClient? get _resolvedClient {
    if (_client != null) return _client;
    try {
      return supa.Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  AuthUser? _mapUser(supa.User? user) {
    if (user == null) return null;
    final metaName = user.userMetadata?['display_name'];
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      displayName: metaName is String && metaName.trim().isNotEmpty
          ? metaName.trim()
          : null,
    );
  }

  @override
  AuthUser? get currentUser => _mapUser(_resolvedClient?.auth.currentUser);

  @override
  Stream<AuthUser?> get authStateChanges {
    final client = _resolvedClient;
    if (client == null) {
      return const Stream<AuthUser?>.empty();
    }
    return client.auth.onAuthStateChange.map(
      (authState) => _mapUser(authState.session?.user),
    );
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _resolvedClient;
    if (client == null) {
      return AuthResult.failure(
        'Cloud sign-in is not configured yet. You can continue using Guest Mode.',
      );
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapUser(response.user);
      if (mapped == null) {
        return AuthResult.failure('Sign-in succeeded without a user session.');
      }
      return AuthResult.ok(mapped);
    } on supa.AuthException catch (e) {
      return AuthResult.failure(e.message);
    } catch (_) {
      return AuthResult.failure(
        'Unable to reach the sign-in service. Check your connection and try again.',
      );
    }
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final client = _resolvedClient;
    if (client == null) {
      return AuthResult.failure(
        'Account creation is not configured yet. Your local progress stays safe in Guest Mode.',
      );
    }

    final cleanName = displayName.trim();
    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: cleanName.isNotEmpty ? {'display_name': cleanName} : null,
      );
      final mapped = _mapUser(response.user);
      if (mapped == null || response.session == null) {
        return AuthResult.failure(
          'Account created. Please verify your email if confirmation is enabled, then sign in.',
        );
      }
      return AuthResult.ok(mapped);
    } on supa.AuthException catch (e) {
      return AuthResult.failure(e.message);
    } catch (_) {
      return AuthResult.failure(
        'Unable to create your account right now. Please try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    final client = _resolvedClient;
    if (client == null) return;
    try {
      await client.auth.signOut();
    } catch (_) {
      // Keep local guest mode working even if remote sign-out fails offline.
    }
  }
}