import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../services/connectivity_service.dart';
import '../../../services/mqtt_service.dart';
import 'sensor_state.dart';

class SensorCubit extends Cubit<SensorState> {
  SensorCubit() : super(SensorDisconnected());

  StreamSubscription<String>? _msgSub;
  StreamSubscription<bool>? _connectivitySub;

  Future<void> connect() async {
    final connected = await MqttService.instance.connect();
    if (connected) {
      _subscribeToMessages();
    } else {
      emit(SensorDisconnected());
    }
    _watchConnectivity();
  }

  void _subscribeToMessages() {
    _msgSub?.cancel();
    final history = state is SensorConnected ? (state as SensorConnected).history : const <TempReading>[];
    emit(SensorConnected(history: history));
    _msgSub = MqttService.instance.messages.listen((payload) {
      final current = state;
      if (current is SensorConnected) emit(current.withReading(payload));
    });
  }

  void _watchConnectivity() {
    _connectivitySub ??= ConnectivityService.instance.onStatusChanged.listen((isOnline) async {
      if (isOnline && !MqttService.instance.isConnected) {
        final reconnected = await MqttService.instance.connect();
        if (reconnected) _subscribeToMessages();
      } else if (!isOnline) {
        emit(SensorDisconnected());
      }
    });
  }

  @override
  Future<void> close() {
    _msgSub?.cancel();
    _connectivitySub?.cancel();
    return super.close();
  }
}
