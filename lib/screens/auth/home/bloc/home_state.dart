import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';

/// Immutable states emitted by [HomeCubit].
sealed class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

/// Initial loading state while preparing the session overview.
final class HomeLoading extends HomeState {
  const HomeLoading();
}

/// Ready state containing the active [session].
final class HomeLoaded extends HomeState {
  /// Active signed-in or demo session.
  final LoginSession session;

  const HomeLoaded(this.session);

  @override
  List<Object?> get props => [session];
}

/// Emitted after the user signs out of the current session.
final class HomeSignedOut extends HomeState {
  const HomeSignedOut();
}
