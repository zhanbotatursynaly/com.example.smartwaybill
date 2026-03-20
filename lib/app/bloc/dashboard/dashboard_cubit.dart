import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/shipment_repository.dart';
import '../../data/services/ai_module_service.dart';
import '../../models/shipment.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final ShipmentRepository _repo;
  final AIModuleService _ai;

  DashboardCubit(this._repo, this._ai) : super(DashboardState.initial());

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final shipments = await _repo.fetchShipments();
      final forecast = await _ai.forecastBorderDelay(shipments);

      emit(state.copyWith(
        isLoading: false,
        totalShipments: shipments.length,
        delivered: shipments.where((s) => s.status == ShipmentStatus.delivered).length,
        inTransit: shipments.where((s) => s.status == ShipmentStatus.inTransit).length,
        unsuccessful: shipments.where((s) => s.status == ShipmentStatus.unsuccessful).length,
        cancelled: shipments.where((s) => s.status == ShipmentStatus.cancelled).length,
        aiForecastSummary: forecast.summary,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }
}
