import '../../core/models/delivery_model.dart';

abstract class AbstractDeliveryRepository {
  Future<List<DeliveryModel>> getDeliveries();
  Future<void> addDelivery(DeliveryModel delivery);
  Future<void> removeDelivery(int cell);
}
