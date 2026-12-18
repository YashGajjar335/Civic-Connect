import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';

/// Immutable states emitted by [LoginCubit].
sealed class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

/// Initial idle state before any authentication attempt.
final class LoginInitial extends LoginState {
  const LoginInitial();
}

/// Submission in progress (either credential sign-in or demo launch).
final class LoginLoading extends LoginState {
  const LoginLoading();
}

/// Authentication succeeded with an active [session].
final class LoginSuccess extends LoginState {
  /// Authenticated or demo session details.
  final LoginSession session;

  const LoginSuccess(this.session);

  @override
  List<Object?> get props => [session];
}

/// Authentication failed with a user-facing [message].
final class LoginFailure extends LoginState {
  /// User-facing failure reason.
  final String message;

  const LoginFailure(this.message);

  @override
  List<Object?> get props => [message];
}
