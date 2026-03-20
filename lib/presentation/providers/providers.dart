import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/auth_models.dart';
import '../../features/waybills/data/waybill_repository.dart';
import '../../features/waybills/domain/waybill_models.dart';

final authRepositoryProvider = Provider((ref) => AuthRepository());
final waybillRepositoryProvider = Provider((ref) => WaybillRepository());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? error;

  AuthState({this.isLoading = false, this.user, this.error});

  AuthState copyWith({bool? isLoading, UserModel? user, String? error}) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(AuthState());

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final auth = await _repo.login(email, password);
      state = state.copyWith(isLoading: false, user: auth.user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final auth = await _repo.register(name, email, password);
      state = state.copyWith(isLoading: false, user: auth.user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final waybillListProvider = StateNotifierProvider<WaybillListNotifier, WaybillListState>((ref) {
  return WaybillListNotifier(ref.read(waybillRepositoryProvider));
});

class WaybillListState {
  final bool isLoading;
  final String? error;
  final List<WaybillModel> waybills;
  final bool hasMore;

  WaybillListState({this.isLoading = false, this.error, this.waybills = const [], this.hasMore = true});

  WaybillListState copyWith({bool? isLoading, String? error, List<WaybillModel>? waybills, bool? hasMore}) {
    return WaybillListState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      waybills: waybills ?? this.waybills,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class WaybillListNotifier extends StateNotifier<WaybillListState> {
  final WaybillRepository _repo;
  int _page = 1;

  WaybillListNotifier(this._repo) : super(WaybillListState(isLoading: true)) {
    load();
  }

  Future<void> load({String? status}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      _page = 1;
      final items = await _repo.getWaybills(userId: userId, page: _page, limit: 20);
      final filtered = status != null
          ? items.where((w) => w.status == status).toList()
          : items;
      state = state.copyWith(isLoading: false, waybills: filtered, hasMore: items.length >= 20);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore({String? status}) async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      _page += 1;
      final items = await _repo.getWaybills(userId: userId, page: _page, limit: 20);
      final filtered = status != null
          ? items.where((w) => w.status == status).toList()
          : items;
      final combined = [...state.waybills, ...filtered];
      state = state.copyWith(isLoading: false, waybills: combined, hasMore: items.length >= 20);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void updateWaybill(WaybillModel updated) {
    state = state.copyWith(
      waybills: state.waybills.map((w) => w.id == updated.id ? updated : w).toList(),
    );
  }

  void removeWaybill(String id) {
    state = state.copyWith(waybills: state.waybills.where((w) => w.id != id).toList());
  }
}

class DashboardStats {
  final int total;
  final int ready;
  final int errors;
  final double successRate;

  DashboardStats({required this.total, required this.ready, required this.errors, required this.successRate});
}

final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final waybills = ref.watch(waybillListProvider).waybills;
  final total = waybills.length;
  final ready = waybills.where((w) => w.status == WaybillStatus.ready).length;
  final errors = waybills.where((w) => w.openMismatchCount > 0).length;
  final successRate = total == 0 ? 0.0 : ((total - errors) / total) * 100.0;
  return DashboardStats(
    total: total,
    ready: ready,
    errors: errors,
    successRate: successRate,
  );
});

enum ScanStep {
  idle,
  processing,
  comparing,
  done,
  error,
}

class ScanState {
  final ScanStep step;
  final double progress;
  final WaybillModel? result;
  final String? error;

  ScanState({this.step = ScanStep.idle, this.progress = 0.0, this.result, this.error});

  ScanState copyWith({ScanStep? step, double? progress, WaybillModel? result, String? error}) {
    return ScanState(
      step: step ?? this.step,
      progress: progress ?? this.progress,
      result: result ?? this.result,
      error: error,
    );
  }
}

class ScanNotifier extends StateNotifier<ScanState> {
  final WaybillRepository _repo;

  ScanNotifier(this._repo) : super(ScanState());

  Future<void> processImage(String path) async {
    state = state.copyWith(step: ScanStep.processing, progress: 0.1, error: null);
    try {
      await Future.delayed(const Duration(seconds: 1));
      state = state.copyWith(step: ScanStep.processing, progress: 0.35);

      // naive scan simulation: load waybills and return first or dummy
      final userId = FirebaseAuth.instance.currentUser?.uid;
      final waybills = userId != null
          ? await _repo.getWaybills(userId: userId, page: 1, limit: 1)
          : [];
      final waybill = waybills.isNotEmpty
          ? waybills.first
          : WaybillModel(
              id: 'demo',
              userId: 'user',
              title: 'Demo',
              status: WaybillStatus.draft,
              paperData: const CargoData(cargoName: 'Demo', weight: 1, quantity: 1),
              electronicData: const CargoData(cargoName: 'Demo', weight: 1, quantity: 1),
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );

      state = state.copyWith(step: ScanStep.comparing, progress: 0.65);
      await Future.delayed(const Duration(seconds: 1));
      state = state.copyWith(step: ScanStep.done, progress: 1.0, result: waybill);
    } catch (e) {
      state = state.copyWith(step: ScanStep.error, progress: 1.0, error: e.toString());
    }
  }

  void reset() {
    state = ScanState();
  }
}

final scanProvider = StateNotifierProvider<ScanNotifier, ScanState>((ref) {
  return ScanNotifier(ref.read(waybillRepositoryProvider));
});
