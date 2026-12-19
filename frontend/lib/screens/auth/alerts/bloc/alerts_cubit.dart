import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/alerts/bloc/alerts_state.dart';
import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';

/// Screen-level [Cubit] managing [AlertsScreen] inbox items and unread state.
class AlertsCubit extends Cubit<AlertsState> {
  final AlertsRepo _repo;

  /// Creates an [AlertsCubit] backed by [_repo].
  AlertsCubit(this._repo) : super(const AlertsState());

  bool get quiet => _repo.quiet;

  /// Loads alerts into memory.
  Future<void> initialize() async {
    emit(state.copyWith(status: AlertsLoadStatus.loading));
    try {
      final items = await _repo.fetchAlerts();
      if (!isClosed) {
        emit(state.copyWith(status: AlertsLoadStatus.ready, items: items));
      }
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: AlertsLoadStatus.failure));
    }
  }

  /// Marks a single alert [alertId] as read.
  Future<void> markRead(String alertId) async {
    try {
      await _repo.read(alertId);
      final next = state.items
          .map(
            (item) => item.id == alertId ? item.copyWith(isRead: true) : item,
          )
          .toList();
      if (!isClosed) {
        emit(state.copyWith(items: next));
      }
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: AlertsLoadStatus.failure));
    }
  }

  /// Marks every alert as read.
  Future<void> markAllRead() async {
    try {
      await _repo.readAll();
      final next = state.items
          .map((item) => item.copyWith(isRead: true))
          .toList();
      if (!isClosed) {
        emit(state.copyWith(items: next));
      }
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: AlertsLoadStatus.failure));
    }
  }

  /// Toggles displaying unread alerts only.
  void toggleUnreadFilter() {
    if (!isClosed) {
      emit(state.copyWith(unreadOnly: !state.unreadOnly));
    }
  }
}
