import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/shipment_repository.dart';
import '../../models/shipment.dart';
import 'deliveries_state.dart';

class DeliveriesCubit extends Cubit<DeliveriesState> {
  final ShipmentRepository _repo;

  DeliveriesCubit(this._repo) : super(DeliveriesState.initial());

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final shipments = await _repo.fetchShipments();
      emit(state.copyWith(isLoading: false, shipments: shipments, clearError: true));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<bool> markDelivered(Shipment shipment) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _repo.updateShipmentStatus(
        shipment: shipment,
        status: ShipmentStatus.delivered,
        details: 'Package delivered successfully.',
      );
      await load();
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
      return false;
    }
  }

  Future<bool> markUnsuccessful(Shipment shipment) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _repo.updateShipmentStatus(
        shipment: shipment,
        status: ShipmentStatus.unsuccessful,
        details: 'Delivery attempt unsuccessful.',
      );
      await load();
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
      return false;
    }
  }
}
