import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';

/// Loading status for [AlertsState].
enum AlertsLoadStatus { initial, loading, ready, failure }

/// Immutable state emitted by [AlertsCubit].
class AlertsState extends Equatable {
  final AlertsLoadStatus status;
  final List<CivicAlertItem> items;
  final bool unreadOnly;

  const AlertsState({
    this.status = AlertsLoadStatus.initial,
    this.items = const [],
    this.unreadOnly = false,
  });

  /// Number of unread alerts.
  int get unreadCount => items.where((item) => !item.isRead).length;

  /// Alerts filtered by [unreadOnly].
  List<CivicAlertItem> get visibleItems =>
      unreadOnly ? items.where((item) => !item.isRead).toList() : items;

  AlertsState copyWith({
    AlertsLoadStatus? status,
    List<CivicAlertItem>? items,
    bool? unreadOnly,
  }) {
    return AlertsState(
      status: status ?? this.status,
      items: items ?? this.items,
      unreadOnly: unreadOnly ?? this.unreadOnly,
    );
  }

  @override
  List<Object?> get props => [status, items, unreadOnly];
}
