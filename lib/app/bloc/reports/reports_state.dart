import '../../models/shipment.dart';

class ReportsState {
  final bool isLoading;
  final List<Shipment> shipments;
  final DateTimeRangeFilter filter;
  final String? error;

  const ReportsState({
    required this.isLoading,
    required this.shipments,
    required this.filter,
    required this.error,
  });

  factory ReportsState.initial() => ReportsState(
        isLoading: false,
        shipments: const [],
        filter: DateTimeRangeFilter.last30Days(),
        error: null,
      );

  ReportsState copyWith({
    bool? isLoading,
    List<Shipment>? shipments,
    DateTimeRangeFilter? filter,
    String? error,
    bool clearError = false,
  }) {
    return ReportsState(
      isLoading: isLoading ?? this.isLoading,
      shipments: shipments ?? this.shipments,
      filter: filter ?? this.filter,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DateTimeRangeFilter {
  final DateTime from;
  final DateTime to;

  const DateTimeRangeFilter({required this.from, required this.to});

  factory DateTimeRangeFilter.last30Days() {
    final now = DateTime.now();
    return DateTimeRangeFilter(from: now.subtract(const Duration(days: 30)), to: now);
  }
}
