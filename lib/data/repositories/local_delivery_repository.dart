import 'dart:convert';

import '../../core/models/delivery_model.dart';
import '../storage/abstract_storage.dart';
import 'abstract_delivery_repository.dart';

class LocalDeliveryRepository implements AbstractDeliveryRepository {
  LocalDeliveryRepository(this._storage, this._userId);

  final AbstractStorage _storage;
  final String _userId;

  String get _key => 'deliveries_$_userId';

  @override
  Future<List<DeliveryModel>> getDeliveries() async {
    final data = await _storage.read(_key);
    if (data == null) return [];
    final list = jsonDecode(data) as List<dynamic>;
    return list
        .map((e) => DeliveryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> addDelivery(DeliveryModel delivery) async {
    final deliveries = await getDeliveries();
    deliveries.add(delivery);
    await _storage.write(
      _key,
      jsonEncode(deliveries.map((d) => d.toJson()).toList()),
    );
  }

  @override
  Future<void> removeDelivery(int cell) async {
    final deliveries = await getDeliveries();
    deliveries.removeWhere((d) => d.cell == cell);
    await _storage.write(
      _key,
      jsonEncode(deliveries.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> replaceAll(List<DeliveryModel> deliveries) => _storage.write(
        _key,
        jsonEncode(deliveries.map((d) => d.toJson()).toList()),
      );
}
