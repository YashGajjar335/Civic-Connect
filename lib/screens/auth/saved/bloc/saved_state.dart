import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/saved/repo/saved_repo.dart';

/// Loading status for [SavedState].
enum SavedLoadStatus { initial, loading, ready, failure }

/// Immutable state emitted by [SavedCubit].
class SavedState extends Equatable {
  final SavedLoadStatus status;
  final List<SavedAlertPlace> alertPlaces;
  final List<ExploreIssue> followedIssues;
  final String? errorMessage;

  const SavedState({
    this.status = SavedLoadStatus.initial,
    this.alertPlaces = const [],
    this.followedIssues = const [],
    this.errorMessage,
  });

  SavedState copyWith({
    SavedLoadStatus? status,
    List<SavedAlertPlace>? alertPlaces,
    List<ExploreIssue>? followedIssues,
    String? errorMessage,
  }) {
    return SavedState(
      status: status ?? this.status,
      alertPlaces: alertPlaces ?? this.alertPlaces,
      followedIssues: followedIssues ?? this.followedIssues,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, alertPlaces, followedIssues, errorMessage];
}
