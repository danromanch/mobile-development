class TempReading {
  const TempReading({required this.value, required this.time});
  final String value;
  final DateTime time;
}

sealed class SensorState {
  const SensorState();
}

class SensorDisconnected extends SensorState {
  const SensorDisconnected();
}

class SensorConnected extends SensorState {
  const SensorConnected({this.latest, this.history = const []});
  final String? latest;
  final List<TempReading> history;

  SensorConnected withReading(String value) {
    final updated = [TempReading(value: value, time: DateTime.now()), ...history];
    if (updated.length > 10) updated.removeLast();
    return SensorConnected(latest: value, history: updated);
  }
}
