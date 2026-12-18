import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/auth/home/repo/home_repo.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_state.dart';

/// Screen-level [Cubit] managing [HomeScreen] state.
class HomeCubit extends Cubit<HomeState> {
  final HomeRepo _repo;

  /// Creates a [HomeCubit] backed by [_repo].
  HomeCubit(this._repo) : super(const HomeLoading());

  /// Initializes the screen for [session].
  Future<void> initialize(LoginSession? session) async {
    emit(const HomeLoading());
    final resolved = await _repo.loadSessionSummary(session);
    if (!isClosed) {
      emit(resolved == null ? const HomeSignedOut() : HomeLoaded(resolved));
    }
  }

  /// Signs out and returns to the login route.
  void signOut() {
    if (!isClosed) {
      emit(const HomeSignedOut());
    }
  }
}
