import 'package:equatable/equatable.dart';

/// Immutable states emitted by [ChangePasswordCubit].
sealed class ChangePasswordState extends Equatable {
  const ChangePasswordState();

  @override
  List<Object?> get props => [];
}

/// Initial idle state before submitting the new password.
final class ChangePasswordInitial extends ChangePasswordState {
  const ChangePasswordInitial();
}

/// Password update request in progress.
final class ChangePasswordLoading extends ChangePasswordState {
  const ChangePasswordLoading();
}

/// Password updated successfully.
final class ChangePasswordSuccess extends ChangePasswordState {
  const ChangePasswordSuccess();
}

/// Password update failed with [message].
final class ChangePasswordFailure extends ChangePasswordState {
  /// User-facing failure reason.
  final String message;

  const ChangePasswordFailure(this.message);

  @override
  List<Object?> get props => [message];
}
