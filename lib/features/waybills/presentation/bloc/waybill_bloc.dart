import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_constants.dart';
import '../../data/waybill_repository.dart';
import '../../domain/waybill_models.dart';

// ─── Events ───────────────────────────────────────────────────
abstract class WaybillEvent extends Equatable {
  @override List<Object?> get props => [];
}
class WaybillsLoaded extends WaybillEvent {}
class WaybillsLoadRequested extends WaybillEvent {}
class WaybillCreated extends WaybillEvent {
  final WaybillModel waybill;
  WaybillCreated(this.waybill);
}
class WaybillCreateRequested extends WaybillEvent {
  final String title;
  final String? documentNumber;
  WaybillCreateRequested({required this.title, this.documentNumber});
}
class WaybillUpdated extends WaybillEvent {
  final WaybillModel waybill;
  WaybillUpdated(this.waybill);
}
class WaybillDeleted extends WaybillEvent {
  final String id;
  WaybillDeleted(this.id);
}
class WaybillImageExtracted extends WaybillEvent {
  final File image;
  final String waybillId;
  WaybillImageExtracted(this.image, this.waybillId);
}
class WaybillMarkReady extends WaybillEvent {
  final String waybillId;
  WaybillMarkReady(this.waybillId);
}
class WaybillCompared extends WaybillEvent {
  final String waybillId;
  WaybillCompared(this.waybillId);
}
class WaybillFixed extends WaybillEvent {
  final String waybillId;
  final CargoData fixedData;
  WaybillFixed(this.waybillId, this.fixedData);
}

// ─── States ───────────────────────────────────────────────────
abstract class WaybillState extends Equatable {
  @override List<Object?> get props => [];
}
class WaybillInitial extends WaybillState {}
class WaybillLoading extends WaybillState {}
class WaybillsLoadSuccess extends WaybillState {
  final List<WaybillModel> waybills;
  WaybillsLoadSuccess(this.waybills);
  @override List<Object?> get props => [waybills];
}
class WaybillActionSuccess extends WaybillState {
  final WaybillModel waybill;
  final String message;
  WaybillActionSuccess(this.waybill, this.message);
  @override List<Object?> get props => [waybill, message];
}
class WaybillOperationSuccess extends WaybillActionSuccess {
  WaybillOperationSuccess(super.waybill, super.message);
}
class WaybillError extends WaybillFailure {
  WaybillError(super.message);
}
class WaybillExtractSuccess extends WaybillState {
  final CargoData extracted;
  WaybillExtractSuccess(this.extracted);
  @override List<Object?> get props => [extracted];
}
class WaybillFailure extends WaybillState {
  final String message;
  WaybillFailure(this.message);
  @override List<Object?> get props => [message];
}

// ─── Bloc ─────────────────────────────────────────────────────
class WaybillBloc extends Bloc<WaybillEvent, WaybillState> {
  final WaybillRepository _repo;
  List<WaybillModel> _cache = [];

  WaybillBloc(this._repo) : super(WaybillInitial()) {
    on<WaybillsLoaded>((event, emit) => _loadHandler(emit));
    on<WaybillsLoadRequested>((event, emit) => _loadHandler(emit));
    on<WaybillCreated>(_onCreate);
    on<WaybillCreateRequested>(_onCreateRequested);
    on<WaybillUpdated>(_onUpdate);
    on<WaybillDeleted>(_onDelete);
    on<WaybillImageExtracted>(_onExtract);
    on<WaybillMarkReady>(_onMarkReady);
    on<WaybillCompared>(_onCompare);
    on<WaybillFixed>(_onFix);
  }

  Future<void> _loadHandler(Emitter<WaybillState> emit) async {
    emit(WaybillLoading());
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        emit(WaybillFailure('User not authenticated'));
        return;
      }
      _cache = await _repo.getWaybills(userId: user.uid);
      emit(WaybillsLoadSuccess(_cache));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onCreateRequested(WaybillCreateRequested event, Emitter<WaybillState> emit) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      emit(WaybillFailure('User not authenticated'));
      return;
    }

    final waybill = WaybillModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user.uid,
      title: event.title,
      status: WaybillStatus.draft,
      paperData: const CargoData(cargoName: '', weight: 0, quantity: 0),
      electronicData: const CargoData(cargoName: '', weight: 0, quantity: 0),
      mismatches: const [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    add(WaybillCreated(waybill));
  }

  Future<void> _onCreate(WaybillCreated event, Emitter<WaybillState> emit) async {
    try {
      final created = await _repo.createWaybill(event.waybill);
      _cache.insert(0, created);
      emit(WaybillOperationSuccess(created, 'Waybill created'));
      emit(WaybillsLoadSuccess(List.from(_cache)));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onUpdate(WaybillUpdated event, Emitter<WaybillState> emit) async {
    try {
      final updated = await _repo.updateWaybill(event.waybill);
      final idx = _cache.indexWhere((w) => w.id == updated.id);
      if (idx != -1) _cache[idx] = updated;
      emit(WaybillOperationSuccess(updated, 'Waybill saved'));
      emit(WaybillsLoadSuccess(List.from(_cache)));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onDelete(WaybillDeleted event, Emitter<WaybillState> emit) async {
    try {
      await _repo.deleteWaybill(event.id);
      _cache.removeWhere((w) => w.id == event.id);
      emit(WaybillsLoadSuccess(List.from(_cache)));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onExtract(WaybillImageExtracted event, Emitter<WaybillState> emit) async {
    emit(WaybillLoading());
    try {
      final data = await _repo.extractFromImage(event.image);
      emit(WaybillExtractSuccess(data));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onCompare(WaybillCompared event, Emitter<WaybillState> emit) async {
    try {
      final waybill = _cache.firstWhere((w) => w.id == event.waybillId);
      if (waybill.paperData == null || waybill.electronicData == null) return;

      // Run comparison offline first, then backend
      final mismatches = WaybillComparer.compare(waybill.paperData!, waybill.electronicData!);
      final status = WaybillComparer.suggestStatus(mismatches);
      final updated = waybill.copyWith(mismatches: mismatches, status: status);
      await _repo.updateWaybill(updated);
      final idx = _cache.indexWhere((w) => w.id == event.waybillId);
      if (idx != -1) _cache[idx] = updated;
      emit(WaybillActionSuccess(updated, 'Comparison complete'));
      emit(WaybillsLoadSuccess(List.from(_cache)));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onMarkReady(WaybillMarkReady event, Emitter<WaybillState> emit) async {
    try {
      final idx = _cache.indexWhere((w) => w.id == event.waybillId);
      if (idx == -1) return;
      final updated = _cache[idx].copyWith(status: WaybillStatus.ready);
      await _repo.updateWaybill(updated);
      _cache[idx] = updated;
      emit(WaybillOperationSuccess(updated, '✅ Document ready for border crossing!'));
      emit(WaybillsLoadSuccess(List.from(_cache)));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  Future<void> _onFix(WaybillFixed event, Emitter<WaybillState> emit) async {
    try {
      final idx = _cache.indexWhere((w) => w.id == event.waybillId);
      if (idx == -1) return;
      final updated = _cache[idx].copyWith(
        fixedData: event.fixedData,
        status: WaybillStatus.ready,
        mismatches: [],
      );
      await _repo.updateWaybill(updated);
      _cache[idx] = updated;
      emit(WaybillActionSuccess(updated, '✅ Document ready for border crossing!'));
      emit(WaybillsLoadSuccess(List.from(_cache)));
    } catch (e) {
      emit(WaybillFailure(_err(e)));
    }
  }

  String _err(dynamic e) {
    if (e.toString().contains('SocketException') || e.toString().contains('ConnectTimeout')) {
      return 'No internet. Changes saved locally.';
    }
    return 'Error: ${e.toString().split('\n').first}';
  }
}
