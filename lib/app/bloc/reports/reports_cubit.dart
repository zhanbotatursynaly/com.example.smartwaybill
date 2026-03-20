import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/shipment_repository.dart';
import '../../models/shipment.dart';
import 'reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  final ShipmentRepository _repo;

  ReportsCubit(this._repo) : super(ReportsState.initial());

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final shipments = await _repo.fetchShipments(from: state.filter.from, to: state.filter.to);
      emit(state.copyWith(isLoading: false, shipments: shipments, clearError: true));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> changeFilter(DateTimeRangeFilter filter) async {
    emit(state.copyWith(filter: filter));
    await load();
  }

  Future<void> createShipment({
    required String shipmentNumber,
    required String receiverName,
    required String receiverPhone,
    required String receiverAddress,
    required double deliveryFee,
  }) async {
    try {
      final now = DateTime.now();
      final shipment = Shipment(
        id: 'ship_${now.millisecondsSinceEpoch}',
        shipmentNumber: shipmentNumber,
        receiverName: receiverName,
        receiverPhone: receiverPhone,
        receiverAddress: receiverAddress,
        deliveryFee: deliveryFee,
        status: ShipmentStatus.pickedUp,
        createdAt: now,
        timeline: [
          ShipmentTimelineEntry(
            title: 'pickedUp',
            details: 'Package picked up from sender.',
            timestamp: now,
            status: ShipmentStatus.pickedUp,
          ),
        ],
      );
      await _repo.createShipment(shipment);
      await load();
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> deleteShipment(String shipmentId) async {
    try {
      await _repo.deleteShipment(shipmentId);
      await load();
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
