import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/alerts/bloc/alerts_state.dart';
import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Screen-level [Cubit] managing [AlertsScreen] inbox items and unread state.
class AlertsCubit extends Cubit<AlertsState> {
  final AlertsRepo _repo;

  /// Creates an [AlertsCubit] backed by [_repo].
  AlertsCubit(this._repo) : super(const AlertsState());

  /// Loads alerts into memory.
  Future<void> initialize() async {
    emit(state.copyWith(status: AlertsLoadStatus.loading));
    try {
      final items = await _repo.fetchAlerts();
      if (!isClosed) {
        emit(state.copyWith(status: AlertsLoadStatus.ready, items: items));
      }
    } on ApiException {
      if (!isClosed) {
        emit(state.copyWith(status: AlertsLoadStatus.failure));
      }
    }
  }

  /// Reloads alerts without the loading state, keeping what the resident has
  /// already marked read on this device.
  Future<void> refresh() async {
    try {
      final items = await _repo.fetchAlerts();
      final readIds = {
        for (final item in state.items)
          if (item.isRead) item.id,
      };
      final merged = items
          .map(
            (item) =>
                readIds.contains(item.id) ? item.copyWith(isRead: true) : item,
          )
          .toList();
      if (!isClosed) {
        emit(state.copyWith(status: AlertsLoadStatus.ready, items: merged));
      }
    } on ApiException {
      // Keep showing the last known alerts.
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
    unawaited(_sync(() => _repo.markRead(alertId)));
  }

  /// Marks every alert as read.
  void markAllRead() {
    final next = state.items.map((item) => item.copyWith(isRead: true)).toList();
    if (!isClosed) {
      emit(state.copyWith(items: next));
    }
    unawaited(_sync(_repo.markAllRead));
  }

  /// Toggles displaying unread alerts only.
  void toggleUnreadFilter() {
    if (!isClosed) {
      emit(state.copyWith(unreadOnly: !state.unreadOnly));
    }
  }

  /// Sends a read-state change to the server. The screen already shows the
  /// change, so a failed request is only corrected on the next refresh.
  Future<void> _sync(Future<void> Function() call) async {
    try {
      await call();
    } on ApiException {
      // The next refresh restores the server's read state.
    }
  }
}
