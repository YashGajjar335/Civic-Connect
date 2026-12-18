import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/saved/bloc/saved_state.dart';
import 'package:civic_connect/screens/auth/saved/repo/saved_repo.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Screen-level [Cubit] managing [SavedScreen] alert locations and followed
/// issues.
class SavedCubit extends Cubit<SavedState> {
  final SavedRepo _repo;

  /// Creates a [SavedCubit] backed by [_repo].
  SavedCubit(this._repo) : super(const SavedState());

  /// Loads initial saved alert locations and followed civic issues.
  Future<void> initialize() async {
    emit(state.copyWith(status: SavedLoadStatus.loading, errorMessage: null));
    try {
      final places = await _repo.fetchAlertPlaces();
      final followed = await _repo.fetchFollowedIssues();
      if (!isClosed) {
        emit(
          state.copyWith(
            status: SavedLoadStatus.ready,
            alertPlaces: places,
            followedIssues: followed,
          ),
        );
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            status: SavedLoadStatus.failure,
            errorMessage: 'Unable to load saved items right now.',
          ),
        );
      }
    }
  }

  /// Reloads places and followed issues without showing the loading state.
  ///
  /// Used when the tab becomes visible again so follows made in Explore show
  /// up. Failures keep the data that is already on screen.
  Future<void> refresh() async {
    try {
      final places = await _repo.fetchAlertPlaces();
      final followed = await _repo.fetchFollowedIssues();
      if (!isClosed) {
        emit(
          state.copyWith(
            status: SavedLoadStatus.ready,
            alertPlaces: places,
            followedIssues: followed,
            errorMessage: null,
          ),
        );
      }
    } catch (_) {
      // Keep showing the last known data.
    }
  }

  /// Adds an alert location subscription.
  Future<void> addPlace({
    required String label,
    required String areaSubtitle,
    int radiusMeters = 500,
  }) async {
    final trimmedLabel = label.trim();
    final trimmedArea = areaSubtitle.trim();
    if (trimmedLabel.isEmpty || trimmedArea.isEmpty) return;
    try {
      final places = await _repo.addAlertPlace(
        SavedAlertPlace(
          id: 'place-${DateTime.now().microsecondsSinceEpoch}',
          label: trimmedLabel,
          areaSubtitle: trimmedArea,
          radiusMeters: radiusMeters,
        ),
      );
      if (!isClosed) {
        emit(state.copyWith(alertPlaces: places, errorMessage: null));
      }
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(errorMessage: e.message));
    }
  }

  /// Removes a saved alert location by [placeId].
  Future<void> removePlace(String placeId) async {
    try {
      final places = await _repo.removeAlertPlace(placeId);
      if (!isClosed) {
        emit(state.copyWith(alertPlaces: places, errorMessage: null));
      }
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(errorMessage: e.message));
    }
  }

  /// Unfollows a saved civic issue from the Following section.
  Future<void> unfollowIssue(String issueId) async {
    try {
      await _repo.unfollowIssue(issueId);
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(errorMessage: e.message));
      return;
    }
    final next = state.followedIssues
        .where((issue) => issue.id != issueId)
        .toList();
    if (!isClosed) {
      emit(state.copyWith(followedIssues: next, errorMessage: null));
    }
  }
}
