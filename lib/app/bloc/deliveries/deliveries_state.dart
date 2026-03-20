import '../../models/shipment.dart';

class DeliveriesState {
  final bool isLoading;
  final List<Shipment> shipments;
  final String? error;

  const DeliveriesState({required this.isLoading, required this.shipments, required this.error});

  factory DeliveriesState.initial() => const DeliveriesState(isLoading: false, shipments: [], error: null);

  DeliveriesState copyWith({bool? isLoading, List<Shipment>? shipments, String? error, bool clearError = false}) {
    return DeliveriesState(
      isLoading: isLoading ?? this.isLoading,
      shipments: shipments ?? this.shipments,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
