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

/// Ready state containing the active [session] and selected dashboard tab.
final class HomeLoaded extends HomeState {
  /// Active signed-in session.
  final LoginSession session;

  /// Active bottom-navigation tab index (`0`: Explore, `1`: Saved, `2`: Alerts, `3`: Profile).
  final int selectedIndex;

  const HomeLoaded(this.session, {this.selectedIndex = 0});

  /// Returns a copy with an updated [selectedIndex].
  HomeLoaded copyWith({int? selectedIndex}) {
    return HomeLoaded(
      session,
      selectedIndex: selectedIndex ?? this.selectedIndex,
    );
  }

  @override
  List<Object?> get props => [session, selectedIndex];
}

/// Emitted after the user signs out of the current session.
final class HomeSignedOut extends HomeState {
  const HomeSignedOut();
}
