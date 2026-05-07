import '../../core/models/delivery_model.dart';
import '../../services/connectivity_service.dart';
import '../services/api_service.dart';
import 'abstract_delivery_repository.dart';
import 'local_delivery_repository.dart';

class HybridDeliveryRepository implements AbstractDeliveryRepository {
  final ApiService _api;
  final LocalDeliveryRepository _cache;
  final ConnectivityService _connectivity;

  HybridDeliveryRepository(this._api, this._cache, this._connectivity);

  @override
  Future<List<DeliveryModel>> getDeliveries() async {
    final online = await _connectivity.hasConnection();
    if (online) {
      try {
        final deliveries = await _api.fetchDeliveries();
        await _cache.replaceAll(deliveries);
        return deliveries;
      } catch (_) {
        // Server unreachable — serve stale cache
        return _cache.getDeliveries();
      }
    }
    return _cache.getDeliveries();
  }

  @override
  Future<void> addDelivery(DeliveryModel delivery) async {
    final online = await _connectivity.hasConnection();
    if (!online) throw Exception('No internet. Cannot add delivery offline.');
    final created = await _api.addDelivery(delivery);
    await _cache.addDelivery(created);
  }

  @override
  Future<void> removeDelivery(int cell) async {
    final online = await _connectivity.hasConnection();
    if (!online) throw Exception('No internet. Cannot remove delivery offline.');
    final deliveries = await _cache.getDeliveries();
    final delivery = deliveries.firstWhere(
      (d) => d.cell == cell,
      orElse: () => throw Exception('Delivery not found.'),
    );
    if (delivery.id == null) throw Exception('Delivery has no server ID.');
    await _api.removeDelivery(delivery.id!);
    await _cache.removeDelivery(cell);
  }
}
