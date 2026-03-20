import '../../features/waybills/domain/waybill_models.dart';

export '../../features/auth/domain/auth_models.dart';
export '../../features/waybills/domain/waybill_models.dart';

typedef Mismatch = MismatchItem;

extension WaybillModelExtensions on WaybillModel {
  CargoData? get extractedData => paperData;
  int get openMismatchCount => mismatches.where((m) => m.severity == MismatchSeverity.high || m.severity == MismatchSeverity.critical).length;
}
