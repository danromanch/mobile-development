import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/delivery_model.dart';
import '../../../data/dependencies/app_dependencies.dart';
import '../../../data/repositories/abstract_delivery_repository.dart';
import '../../../services/connectivity_service.dart';
import '../../../services/mqtt_service.dart';
import 'delivery_state.dart';

class DeliveryCubit extends Cubit<DeliveryState> {
  DeliveryCubit() : super(DeliveryInitial());

  AbstractDeliveryRepository? _repo;
  StreamSubscription<bool>? _connectivitySub;

  Future<void> load() async {
    emit(DeliveryLoading());
    try {
      final user = await AppDependencies.userRepository.getUser();
      if (user == null) {
        emit(DeliveryLoggedOut());
        return;
      }
      _repo = AppDependencies.deliveryRepositoryFor(user.email);
      final deliveries = await _repo!.getDeliveries()
        ..sort((a, b) => a.cell.compareTo(b.cell));
      final isOnline = await ConnectivityService.instance.hasConnection();
      emit(DeliveryReady(user: user, deliveries: deliveries, isOnline: isOnline));
      _monitorConnectivity();
    } catch (_) {
      emit(DeliveryLoggedOut());
    }
  }

  void _monitorConnectivity() {
    _connectivitySub = ConnectivityService.instance.onStatusChanged.listen((isOnline) {
      final current = state;
      if (current is DeliveryReady) emit(current.copyWith(isOnline: isOnline));
    });
  }

  Future<void> addDelivery(DeliveryModel delivery) async {
    final current = state;
    if (current is! DeliveryReady || _repo == null) return;
    try {
      await _repo!.addDelivery(delivery);
      final updated = await _repo!.getDeliveries()
        ..sort((a, b) => a.cell.compareTo(b.cell));
      emit(current.copyWith(deliveries: updated));
    } catch (e) {
      emit(DeliveryActionError(message: e.toString(), previous: current));
      emit(current);
    }
  }

  Future<void> removeDelivery(int cell) async {
    final current = state;
    if (current is! DeliveryReady || _repo == null) return;
    try {
      await _repo!.removeDelivery(cell);
      final updated = List<DeliveryModel>.from(current.deliveries)
        ..removeWhere((d) => d.cell == cell);
      emit(current.copyWith(deliveries: updated));
    } catch (e) {
      emit(DeliveryActionError(message: e.toString(), previous: current));
      emit(current);
    }
  }

  Future<void> logout() async {
    await MqttService.instance.disconnect();
    await AppDependencies.clearSession();
    emit(DeliveryLoggedOut());
  }

  @override
  Future<void> close() {
    _connectivitySub?.cancel();
    return super.close();
  }
}
