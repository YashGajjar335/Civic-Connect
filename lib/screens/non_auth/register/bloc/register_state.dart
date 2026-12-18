import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:equatable/equatable.dart';

/// Immutable states emitted by [RegisterCubit].
sealed class RegisterState extends Equatable {
  const RegisterState();

  @override
  List<Object?> get props => [];
}

/// Initial idle state before form submission.
final class RegisterInitial extends RegisterState {
  const RegisterInitial();
}

/// Account creation or demo launch in progress.
final class RegisterLoading extends RegisterState {
  const RegisterLoading();
}

/// Registration succeeded with an active [session].
final class RegisterSuccess extends RegisterState {
  /// Authenticated or demo session details.
  final LoginSession session;

  const RegisterSuccess(this.session);

  @override
  List<Object?> get props => [session];
}

/// Registration failed with a user-facing [message].
final class RegisterFailure extends RegisterState {
  /// User-facing failure reason.
  final String message;

  const RegisterFailure(this.message);

  @override
  List<Object?> get props => [message];
}
