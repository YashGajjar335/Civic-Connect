import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/alerts/bloc/alerts_state.dart';
import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';

/// Screen-level [Cubit] managing [AlertsScreen] inbox items and unread state.
class AlertsCubit extends Cubit<AlertsState> {
  final AlertsRepo _repo;

  /// Creates an [AlertsCubit] backed by [_repo].
  AlertsCubit(this._repo) : super(const AlertsState());

  /// Loads alerts into memory.
  Future<void> initialize() async {
    emit(state.copyWith(status: AlertsLoadStatus.loading));
    final items = await _repo.fetchAlerts();
    if (!isClosed) {
      emit(state.copyWith(status: AlertsLoadStatus.ready, items: items));
    }
  }

  /// Marks a single alert [alertId] as read.
  void markRead(String alertId) {
    final next = state.items
        .map((item) => item.id == alertId ? item.copyWith(isRead: true) : item)
        .toList();
    if (!isClosed) {
      emit(state.copyWith(items: next));
    }
  }

  /// Marks every alert as read.
  void markAllRead() {
    final next = state.items.map((item) => item.copyWith(isRead: true)).toList();
    if (!isClosed) {
      emit(state.copyWith(items: next));
    }
  }

  /// Toggles displaying unread alerts only.
  void toggleUnreadFilter() {
    if (!isClosed) {
      emit(state.copyWith(unreadOnly: !state.unreadOnly));
    }
  }
}
