import 'package:flutter/material.dart';

import '../../../app_theme.dart';

class TempReading {
  TempReading({required this.value, required this.time});
  final String value;
  final DateTime time;
}

class TemperatureCard extends StatelessWidget {
  const TemperatureCard({
    super.key,
    required this.connected,
    required this.latest,
    required this.history,
  });

  final bool connected;
  final String? latest;
  final List<TempReading> history;

  String _timeLabel(DateTime t) {
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                const Icon(
                  Icons.thermostat_outlined,
                  size: 20,
                  color: AppTheme.accent,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Temperature Monitor',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: connected ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: connected ? Colors.green : Colors.red,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        connected ? Icons.circle : Icons.circle_outlined,
                        size: 8,
                        color: connected ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        connected ? 'Connected' : 'Disconnected',
                        style: TextStyle(
                          fontSize: 11,
                          color: connected ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: latest != null
                ? Row(
                    children: [
                      Text(
                        latest!,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          '°C',
                          style: TextStyle(fontSize: 18, color: AppTheme.subtle),
                        ),
                      ),
                    ],
                  )
                : Text(
                    connected ? 'Waiting for data…' : 'MQTT not connected',
                    style: const TextStyle(color: AppTheme.subtle, fontSize: 14),
                  ),
          ),
          if (history.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppTheme.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Text(
                'Recent readings',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            ...history.take(5).map(
                  (r) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${r.value} °C',
                          style: const TextStyle(fontSize: 14, color: AppTheme.primary),
                        ),
                        Text(
                          _timeLabel(r.time),
                          style: const TextStyle(fontSize: 12, color: AppTheme.subtle),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}
