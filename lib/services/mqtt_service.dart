import 'dart:async';
import 'dart:io';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService {
  MqttService._();
  static final MqttService instance = MqttService._();

  static const _broker = 'broker.hivemq.com';
  static const _port = 1883;
  static const _topic = 'sensor/temperature';

  MqttServerClient? _client;

  // Persistent broadcast stream – home screen subscribes here.
  final _controller = StreamController<String>.broadcast();
  Stream<String> get messages => _controller.stream;

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  Future<bool> connect() async {
    if (isConnected) return true;

    final clientId = 'smartbox_${DateTime.now().millisecondsSinceEpoch}';
    _client = MqttServerClient.withPort(_broker, clientId, _port)
      ..logging(on: false)
      ..keepAlivePeriod = 30
      ..connectTimeoutPeriod = 8000
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean()
          .withWillQos(MqttQos.atMostOnce);

    try {
      await _client!.connect();
    } on NoConnectionException {
      _client!.disconnect();
      return false;
    } on SocketException {
      _client!.disconnect();
      return false;
    } catch (_) {
      _client?.disconnect();
      return false;
    }

    if (_client!.connectionStatus!.state != MqttConnectionState.connected) {
      return false;
    }

    _client!.subscribe(_topic, MqttQos.atMostOnce);
    _client!.updates!.listen(_onMessage);
    return true;
  }

  void _onMessage(List<MqttReceivedMessage<MqttMessage>> events) {
    for (final event in events) {
      final msg = event.payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(
        msg.payload.message,
      );
      if (!_controller.isClosed) _controller.add(payload);
    }
  }

  Future<void> disconnect() async {
    _client?.disconnect();
    _client = null;
  }
}
