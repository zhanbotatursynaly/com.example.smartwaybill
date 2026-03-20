class DashboardState {
  final bool isLoading;
  final int totalShipments;
  final int delivered;
  final int inTransit;
  final int unsuccessful;
  final int cancelled;
  final String aiForecastSummary;
  final String? error;

  const DashboardState({
    required this.isLoading,
    required this.totalShipments,
    required this.delivered,
    required this.inTransit,
    required this.unsuccessful,
    required this.cancelled,
    required this.aiForecastSummary,
    required this.error,
  });

  factory DashboardState.initial() => const DashboardState(
        isLoading: false,
        totalShipments: 0,
        delivered: 0,
        inTransit: 0,
        unsuccessful: 0,
        cancelled: 0,
        aiForecastSummary: 'AI forecast will appear after loading shipment data.',
        error: null,
      );

  DashboardState copyWith({
    bool? isLoading,
    int? totalShipments,
    int? delivered,
    int? inTransit,
    int? unsuccessful,
    int? cancelled,
    String? aiForecastSummary,
    String? error,
    bool clearError = false,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      totalShipments: totalShipments ?? this.totalShipments,
      delivered: delivered ?? this.delivered,
      inTransit: inTransit ?? this.inTransit,
      unsuccessful: unsuccessful ?? this.unsuccessful,
      cancelled: cancelled ?? this.cancelled,
      aiForecastSummary: aiForecastSummary ?? this.aiForecastSummary,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
