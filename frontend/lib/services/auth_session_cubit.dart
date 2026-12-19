import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/models/auth_user_model.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/services/local_session_store.dart';

/// App-wide authentication store state holding the active [LoginSession] and
/// [AuthUserModel] so any widget can verify whether a user is logged in.
class AuthSessionState extends Equatable {
  /// Currently authenticated session, or `null` when signed out.
  final LoginSession? session;

  /// Creates an [AuthSessionState].
  const AuthSessionState({this.session});

  /// Whether a valid authenticated user session is active.
  bool get isLoggedIn => session?.isLoggedIn ?? false;

  /// Full user profile for the signed-in user, or `null` when signed out.
  AuthUserModel? get user => session?.resolvedUser;

  /// Active bearer token, or empty string when signed out.
  String get token => session?.token ?? '';

  @override
  List<Object?> get props => [session];
}

/// Global BLoC store keeping authenticated user state synchronized with
/// [LocalSessionStore].
class AuthSessionCubit extends Cubit<AuthSessionState> {
  final LocalSessionStore _store;

  /// Creates an [AuthSessionCubit] preloaded with [initialSession].
  AuthSessionCubit({LoginSession? initialSession, LocalSessionStore? store})
    : _store = store ?? LocalSessionStore.instance,
      super(
        AuthSessionState(
          session: (initialSession?.isLoggedIn ?? false)
              ? initialSession
              : null,
        ),
      );

  /// Safely returns the ancestor [AuthSessionCubit], or `null` when not
  /// provided (for example in isolated screen tests).
  static AuthSessionCubit? maybeOf(BuildContext context) {
    try {
      return BlocProvider.of<AuthSessionCubit>(context);
    } catch (_) {
      return null;
    }
  }

  /// Stores the entire [session] in [LocalSessionStore] and updates global
  /// state.
  Future<void> setAuthenticatedSession(LoginSession session) async {
    if (!session.isLoggedIn) return;
    await _store.saveSession(session);
    unawaited(AppTelemetry.setUserId(session.id.isNotEmpty ? session.id : null));
    if (!isClosed) {
      emit(AuthSessionState(session: session));
    }
  }

  /// Reloads session state from [LocalSessionStore].
  Future<void> syncFromStorage() async {
    final stored = await _store.getSession();
    if (!isClosed) {
      emit(
        AuthSessionState(
          session: (stored?.isLoggedIn ?? false) ? stored : null,
        ),
      );
    }
  }

  /// Signs out remotely (if reachable), clears local storage, and resets
  /// global authentication state.
  Future<void> clearSession() async {
    await AuthSession.signOut();
    unawaited(AppTelemetry.setUserId(null));
    if (!isClosed) {
      emit(const AuthSessionState());
    }
  }
}
